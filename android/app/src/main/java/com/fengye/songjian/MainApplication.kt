package com.fengye.songjian

import android.app.Application
import android.content.res.Configuration
import com.facebook.react.PackageList
import com.facebook.react.ReactApplication
import com.facebook.react.ReactHost
import com.facebook.react.ReactNativeApplicationEntryPoint.loadReactNative
import com.fengye.songjian.appWidget.NativeAppWidgetPackage
import com.fengye.songjian.appWidget.PlaybackWidgets
import com.fengye.songjian.audio.NativeAudioPackage
import com.fengye.songjian.download.NativeDownloadPackage
import com.fengye.songjian.floatingLyric.NativeFloatingLyricPackage
import com.fengye.songjian.mediaScanner.NativeMediaScannerPackage
import com.fengye.songjian.sharedStorage.NativeSharedStoragePackage
import com.fengye.songjian.system.NativeSystemPackage
import com.fengye.songjian.tags.NativeAudioTagsPackage
import com.fengye.songjian.timer.NativeTimerPackage
import expo.modules.ApplicationLifecycleDispatcher
import expo.modules.ExpoReactHostFactory

class MainApplication : Application(), ReactApplication {

  override val reactHost: ReactHost by lazy {
    ExpoReactHostFactory.getDefaultReactHost(
      context = applicationContext,
      packageList =
        PackageList(this).packages.apply {
          // Packages that cannot be autolinked yet can be added manually here, for example:
          // add(MyReactNativePackage())
          add(NativeAudioPackage())
          add(NativeDownloadPackage())
          add(NativeSystemPackage())
          add(NativeTimerPackage())
          add(NativeAudioTagsPackage())
          add(NativeFloatingLyricPackage())
          add(NativeMediaScannerPackage())
          add(NativeSharedStoragePackage())
          add(NativeAppWidgetPackage())
        },
    )
  }

  override fun onCreate() {
    super.onCreate()
    loadReactNative(this)
    ApplicationLifecycleDispatcher.onApplicationCreate(this)
    // 进程新起时 JS 尚未接上引擎：小部件先画成快照态（按钮打开 App），接上后自会重画
    PlaybackWidgets.refresh(this)
  }

  override fun onConfigurationChanged(newConfig: Configuration) {
    super.onConfigurationChanged(newConfig)
    ApplicationLifecycleDispatcher.onConfigurationChanged(this, newConfig)
    // 深浅色 / 语言 / 字号变化：低版本的颜色与文案是渲染时解析的，S+ 的尺寸取舍也依赖字号
    PlaybackWidgets.refresh(this)
  }
}
