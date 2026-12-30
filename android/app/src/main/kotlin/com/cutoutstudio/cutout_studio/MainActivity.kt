package com.cutoutstudio.cutout_studio

import ai.onnxruntime.*
import android.content.ContentValues
import android.graphics.*
import android.os.Build
import android.provider.MediaStore.Images.Media
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.FloatBuffer
import java.security.MessageDigest
import java.util.concurrent.Executors
import kotlin.math.*

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private val env by lazy { OrtEnvironment.getEnvironment() }
    private var session: OrtSession? = null
    private var updateChannel: UpdateChannel? = null

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        updateChannel = UpdateChannel(this, engine.dartExecutor.binaryMessenger)
        // UI-only native palette. Android 12+ supplies wallpaper-derived
        // system accents; no project files, permissions or network required.
        MethodChannel(engine.dartExecutor.binaryMessenger, "cutout_studio/appearance")
            .setMethodCallHandler { call, result ->
                if (call.method != "wallpaperSeed") {
                    result.notImplemented()
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    result.success(getColor(android.R.color.system_accent1_500))
                } else {
                    result.success(null)
                }
            }
        MethodChannel(engine.dartExecutor.binaryMessenger, "studio").setMethodCallHandler { call, result ->
            worker.execute {
                try {
                    val value: Any = when (call.method) {
                        "cut" -> cut(File(call.argument<String>("path")!!),
                            call.argument<Double>("threshold") ?: .5, call.argument<List<List<Double>>>("strokes").orEmpty())
                        "adjust" -> adjust(File(call.argument<String>("path")!!),
                            call.argument<List<Double>>("values")!!)
                        "save" -> save(call.argument<ByteArray>("png")!!, call.argument<Boolean>("jpg")!!)
                        else -> error("Unknown operation")
                    }
                    runOnUiThread { result.success(value) }
                } catch (e: OutOfMemoryError) {
                    Log.e("CutoutStudio", "Not enough memory for image operation", e)
                    runOnUiThread { result.error("memory", "Not enough memory. Try one smaller photo at a time.", null) }
                } catch (e: LinkageError) {
                    Log.e("CutoutStudio", "Native image engine could not load", e)
                    runOnUiThread { result.error("engine", "The image engine could not start. Update Cutout Studio.", null) }
                } catch (e: Exception) {
                    Log.e("CutoutStudio", "Image operation failed", e)
                    runOnUiThread { result.error("studio", e.message ?: "Image processing failed", null) }
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, "cutout_studio/appearance")
            .setMethodCallHandler(null)
        updateChannel?.close()
        updateChannel = null
        super.cleanUpFlutterEngine(engine)
    }

    override fun onDestroy() {
        worker.execute { session?.close() }
        worker.shutdown()
        super.onDestroy()
    }

    private fun infer(bitmap: Bitmap): Bitmap {
        val model = session ?: OrtSession.SessionOptions().use { options ->
            options.setIntraOpNumThreads(2)
            env.createSession(assets.open("u2netp.onnx").use { it.readBytes() }, options)
        }.also { session = it }
        val n = 320 * 320
        val pixels = IntArray(n)
        val scaled = Bitmap.createScaledBitmap(bitmap,320,320,true)
        try {
            scaled.getPixels(pixels,0,320,0,0,320,320)
        } finally {
            if (scaled !== bitmap) scaled.recycle()
        }
        val rgb = FloatArray(3*n)
        var peak = 1
        for ((i,c) in pixels.withIndex()) {
            rgb[i] = Color.red(c).toFloat()
            rgb[n+i] = Color.green(c).toFloat()
            rgb[2*n+i] = Color.blue(c).toFloat()
            peak = maxOf(peak,Color.red(c),Color.green(c),Color.blue(c))
        }
        val mean = floatArrayOf(.485f,.456f,.406f)
        val std = floatArrayOf(.229f,.224f,.225f)
        for (i in rgb.indices) rgb[i] = (rgb[i]/peak - mean[i/n])/std[i/n]
        val out = FloatArray(n)
        OnnxTensor.createTensor(env,FloatBuffer.wrap(rgb), longArrayOf(1,3,320,320)).use { input ->
            model.run(mapOf(model.inputNames.first() to input),setOf(model.outputNames.first())).use {
                (it[0] as OnnxTensor).floatBuffer.get(out)
            }
        }
        val low = out.minOrNull()!!
        val range = out.maxOrNull()!! - low
        require(range > .05f) { "No clear subject. Try a closer photo." }
        for(i in pixels.indices) {
            val gray = ((out[i]-low)*255/range).roundToInt()
            pixels[i] = Color.rgb(gray,gray,gray)
        }
        return Bitmap.createBitmap(pixels,320,320,Bitmap.Config.ARGB_8888)
    }

    private fun Bitmap.write(file: File) {
        val temp = File(file.path+".part")
        temp.outputStream().buffered().use { check(compress(Bitmap.CompressFormat.PNG,100,it)) }
        check(temp.renameTo(file))
    }

    private fun cut(file: File, threshold: Double, strokes: List<List<Double>>): List<Any> {
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use {
            val buffer = ByteArray(65536)
            while(true) {
                val count = it.read(buffer)
                if(count < 0) break
                digest.update(buffer,0,count)
            }
        }
        val key = digest.digest().joinToString("") { "%02x".format(it) }
        val src = File(filesDir,"$key.src")
        val token = if(strokes.isEmpty()) "$threshold" else java.util.UUID.randomUUID().toString()
        val dest = File(filesDir,"$key-$token.png")
        val info = File(filesDir,"$key-$token.bounds")
        fun result() = listOf(src.path,dest.path) + info.readText().split(",").map { it.toInt() }
        if (dest.exists() && info.exists() && src.exists()) return result()
        val image = ImageDecoder.decodeBitmap(ImageDecoder.createSource(file)) { d,header,_ ->
            val s = header.size
            val scale = min(1.0,2048.0/max(s.width,s.height))
            d.setTargetSize(max(1,(s.width*scale).roundToInt()),max(1,(s.height*scale).roundToInt()))
            d.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            d.isMutableRequired = true
            d.setTargetColorSpace(ColorSpace.get(ColorSpace.Named.SRGB))
        }
        try {
            val w = image.width
            val h = image.height
            val cached = File(cacheDir,"$key.mask")
            val mask = Bitmap.createBitmap(w,h,Bitmap.Config.ARGB_8888)
            var left=w
            var top=h
            var right=0
            var bottom=0
            try {
                val canvas = Canvas(mask)
                val existing = BitmapFactory.decodeFile(cached.path)
                val small = existing ?: infer(image)
                try {
                    if (existing == null) small.write(cached)
                    canvas.drawBitmap(small,null,Rect(0,0,w,h),Paint(Paint.FILTER_BITMAP_FLAG))
                } finally {
                    small.recycle()
                }
                val brush = Paint(Paint.ANTI_ALIAS_FLAG)
                for(point in strokes) {
                    brush.color = if(point[3]>0) Color.WHITE else Color.BLACK
                    canvas.drawCircle(point[0].toFloat(),point[1].toFloat(),point[2].toFloat(),brush)
                }
                image.setHasAlpha(true)
                val row = IntArray(w)
                val alpha = IntArray(w)
                for(y in 0 until h) {
                    image.getPixels(row,0,w,0,y,w,1)
                    mask.getPixels(alpha,0,w,0,y,w,1)
                    for(x in row.indices) {
                        val a = ((Color.red(alpha[x])/255.0-threshold)*2+.5).coerceIn(0.0,1.0)
                        val opacity = (a*Color.alpha(row[x])).roundToInt()
                        if(opacity>3) {
                            left=min(x,left); right=max(x+1,right)
                            top=min(y,top); bottom=y+1
                        }
                        row[x]=(row[x] and 0xffffff) or (opacity shl 24)
                    }
                    image.setPixels(row,0,w,0,y,w,1)
                }
            } finally {
                mask.recycle()
            }
            require(right>left) { "Empty cutout. Reduce the threshold." }
            if(!src.exists()) {
                val temp = File(src.path+".part")
                file.copyTo(temp,overwrite=true)
                check(temp.renameTo(src))
            }
            val crop = Bitmap.createBitmap(image,left,top,right-left,bottom-top)
            try {
                crop.write(dest)
            } finally {
                if (crop !== image) crop.recycle()
            }
            info.writeText("$w,$h,$left,$top,$right,$bottom")
            return result()
        } finally {
            image.recycle()
        }
    }

    private fun adjust(file: File, v: List<Double>): String {
        val image = BitmapFactory.decodeFile(file.path,BitmapFactory.Options().apply { inMutable=true })
        val w=image.width
        val h=image.height
        val data=IntArray(w*h)
        image.getPixels(data,0,w,0,0,w,h)
        val gain=2.0.pow(v[3])
        val row=IntArray(w)
        for(y in 0 until h) {
            for(x in row.indices) {
                val i=y*w+x
                val c=data[i]
                val light=.299*Color.red(c)+.587*Color.green(c)+.114*Color.blue(c)
                val lift=v[6]*max(0.0,128-light)*.65
                fun channel(shift:Int,balance:Double):Int {
                    fun sample(j:Int) = (data[j] ushr shift) and 255
                    val raw=sample(i)
                    var value=raw+v[4]*(raw-light)
                    if(v[2]!=0.0 && x in 1 until w-1 && y in 1 until h-1) {
                        value+=v[2]*(raw-(sample(i-1)+sample(i+1)+sample(i-w)+sample(i+w))*.25)
                    }
                    return (((value*gain-128)*(1+v[1])+128)+v[0]*64+balance*32+lift).roundToInt().coerceIn(0,255)
                }
                row[x]=Color.argb(Color.alpha(c),channel(16,v[5]),channel(8,0.0),channel(0,-v[5]))
            }
            image.setPixels(row,0,w,0,y,w,1)
        }
        val out=File.createTempFile("edit",".png",filesDir)
        image.write(out)
        image.recycle()
        return out.path
    }

    private fun save(bytes: ByteArray, jpg: Boolean): String {
        val name="Studio-${System.currentTimeMillis()}." + if(jpg) "jpg" else "png"
        val values=ContentValues().apply {
            put(Media.DISPLAY_NAME,name)
            put(Media.MIME_TYPE,if(jpg) "image/jpeg" else "image/png")
            put(Media.RELATIVE_PATH,"Pictures/Cutout Studio")
            put(Media.IS_PENDING,1)
        }
        val uri=checkNotNull(contentResolver.insert(Media.EXTERNAL_CONTENT_URI,values))
        try {
            checkNotNull(contentResolver.openOutputStream(uri)).use {
                if(jpg) {
                    val image=BitmapFactory.decodeByteArray(bytes,0,bytes.size,BitmapFactory.Options().apply { inMutable=true })
                    Canvas(image).drawColor(Color.WHITE,PorterDuff.Mode.DST_OVER)
                    check(image.compress(Bitmap.CompressFormat.JPEG,96,it))
                    image.recycle()
                } else it.write(bytes)
            }
            check(contentResolver.update(uri,ContentValues().apply {put(Media.IS_PENDING,0)},null,null)>0)
        } catch(e:Exception) {
            contentResolver.delete(uri,null,null)
            throw e
        }
        return name
    }
}
