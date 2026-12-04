-keep class org.yaml.snakeyaml.** { *; }
-dontwarn org.yaml.snakeyaml.**
-keep class java.beans.** { *; }
-dontwarn java.beans.**
-keep class org.tensorflow.** { *; }
-keep interface org.tensorflow.** { *; }
-dontwarn org.tensorflow.**
-keep class com.google.ai.edge.litert.** { *; }
-keep interface com.google.ai.edge.litert.** { *; }
-dontwarn com.google.ai.edge.litert.**
-keep class com.ultralytics.yolo.** { *; }
-keep class com.github.dart_lang.jni.** { *; }
-keep class com.baseflow.permissionhandler.** { *; }
-dontwarn ai.onnxruntime.**
-keepclasseswithmembernames class * {
    native <methods>;
}
