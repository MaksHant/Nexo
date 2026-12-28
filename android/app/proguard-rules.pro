# Readable crash traces.
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# OkHttp, Okio, Play Services (Nearby), ML Kit and CameraX ship their own consumer rules.
# OkHttp optionally probes these TLS providers; they are not present on Android.
-dontwarn org.conscrypt.**
-dontwarn org.bouncycastle.**
-dontwarn org.openjsse.**

# The input half calls BubbleController.INSTANCE.setSuppressed(String, boolean) (and optionally
# setLeaseHolder(String)) by reflection; keep the class name, INSTANCE and those methods.
-keep class com.maks.nexo.clipboard.bubble.BubbleController {
    public static final com.maks.nexo.clipboard.bubble.BubbleController INSTANCE;
    public final void setSuppressed(java.lang.String, boolean);
    public final void setLeaseHolder(java.lang.String);
}
# NetHooks falls back to ClipboardSync.pushNow(String) by reflection.
-keep class com.maks.nexo.clipboard.ClipboardSync {
    public static final com.maks.nexo.clipboard.ClipboardSync INSTANCE;
    public final void pushNow(java.lang.String);
    public static void pushNow(java.lang.String);
}
