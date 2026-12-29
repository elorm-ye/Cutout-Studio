package com.cutoutstudio.cutout_studio

import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

/** APKs are offered to Android's interactive installer only after identity checks. */
class UpdateChannel(private val activity: MainActivity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "cutout_studio/update")
    private val pm = activity.packageManager
    private val prefs = activity.getSharedPreferences("app_updates", Context.MODE_PRIVATE)

    @Suppress("DEPRECATION")
    private val signingFlag =
        if (Build.VERSION.SDK_INT >= 28) PackageManager.GET_SIGNING_CERTIFICATES
        else PackageManager.GET_SIGNATURES

    @Suppress("DEPRECATION")
    private fun certificate(info: PackageInfo): String {
        val signatures = if (Build.VERSION.SDK_INT >= 28) info.signingInfo?.apkContentsSigners
            else info.signatures
        require(signatures?.size == 1) { "APK must have exactly one signer" }
        return MessageDigest.getInstance("SHA-256").digest(signatures!!.single().toByteArray())
            .joinToString("") { "%02x".format(it.toInt() and 0xff) }
    }

    @Suppress("DEPRECATION")
    private fun versionCode(info: PackageInfo): Long =
        if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()

    @Suppress("DEPRECATION")
    private fun installed(): PackageInfo = pm.getPackageInfo(activity.packageName, signingFlag)

    init {
        channel.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "installed" -> {
                        val info = installed()
                        result.success(mapOf("version" to info.versionName, "build" to versionCode(info),
                            "certificate" to certificate(info)))
                    }
                    "automaticEnabled" -> result.success(prefs.getBoolean("enabled", false))
                    "setAutomaticEnabled" -> {
                        val enabled = requireNotNull(call.argument<Boolean>("enabled"))
                        check(prefs.edit().putBoolean("enabled", enabled).commit())
                        result.success(null)
                    }
                    "claimAutomaticCheck" -> {
                        val now = System.currentTimeMillis()
                        val last = prefs.getLong("last", 0L)
                        val due = prefs.getBoolean("enabled", false) &&
                            (last > now || now - last >= 24 * 60 * 60 * 1000L)
                        result.success(due && prefs.edit().putLong("last", now).commit())
                    }
                    "canInstall" -> result.success(pm.canRequestPackageInstalls())
                    "openInstallSettings" -> {
                        activity.startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                            Uri.parse("package:${activity.packageName}")))
                        result.success(null)
                    }
                    "install" -> {
                        val path = requireNotNull(call.argument<String>("path"))
                        val build = requireNotNull(call.argument<Number>("build")).toLong()
                        val expected = requireNotNull(call.argument<String>("certificate"))
                        val version = requireNotNull(call.argument<String>("version"))
                        install(path, build, version, expected)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (_: Exception) {
                result.error("UPDATE_UNAVAILABLE", "Android could not verify or install the update.", null)
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun install(path: String, build: Long, version: String, expected: String) {
        require(pm.canRequestPackageInstalls())
        val file = File(path).canonicalFile
        val updates = File(activity.cacheDir, "updates").canonicalFile
        require(file.parentFile == updates && file.name == "cutout-studio-$build.apk" && file.isFile)
        val current = installed()
        val archive = requireNotNull(pm.getPackageArchiveInfo(file.path, signingFlag))
        require(archive.packageName == activity.packageName)
        require(versionCode(archive) == build && build > versionCode(current))
        require(archive.versionName == version)
        require(expected == certificate(current) && expected == certificate(archive))
        val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.updates", file)
        activity.startActivity(Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        })
    }

    fun close() = channel.setMethodCallHandler(null)
}
