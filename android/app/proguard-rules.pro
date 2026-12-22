# Flutter 引擎与插件保护规则
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# 保留泛型签名与注解（R8 Full Mode 下 Gson / 反射 / WebView JS 回调所需）
-keepattributes Signature
-keepattributes *Annotation*
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}

# Gson（flutter_local_notifications / 插件序列化依赖）
-keep class com.google.gson.** { *; }
-keep class com.google.gson.reflect.** { *; }
-dontwarn com.google.gson.**

# 腾讯验证码插件（WebView / JS 桥接回调）
-keep class **.*TencentCaptcha* { *; }
-keep class com.tencent.** { *; }
-dontwarn com.tencent.**
