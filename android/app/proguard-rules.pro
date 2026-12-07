# Razorpay checkout (used for program payments).
-keepattributes *Annotation*
-dontwarn com.razorpay.**
-keep class com.razorpay.** {*;}
-optimizations !method/inlining/*
-keepclasseswithmembers class * {
    public void onPayment*(...);
}

# Facebook login and the YouTube player use reflection; keep them.
-keep class com.facebook.** { *; }
-dontwarn com.facebook.**
-dontwarn com.google.android.play.core.**

# Referenced by a library but not on Android (R8 asked for these).
-dontwarn java.awt.event.ActionListener
-dontwarn javax.swing.SwingUtilities
-dontwarn javax.swing.Timer
