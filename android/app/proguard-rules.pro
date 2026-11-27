#-keepattributes SourceFile,LineNumberTable
#-keep public class * extends java.lang.Exception
#-keepclassmembers class * {
#    @android.webkit.JavascriptInterface <methods>;
#}
#-keepattributes JavascriptInterface
#-keepattributes *Annotation*
#-keepattributes Signature
##-optimizations !method/inlining/*
#-keeppackagenames
#-keepnames class androidx.navigation.fragment.NavHostFragment
#-keep class * extends androidx.fragment.app.Fragment{}
#-keepnames class * extends android.os.Parcelable
#-keepnames class * extends java.io.Serializable
#-keepclassmembers enum * {
#    public static **[] values();
#    public static ** valueOf(java.lang.String);
#}
#-dontwarn androidx.databinding.**
#-keep class androidx.databinding.** { *; }
#-keepclassmembers class * extends androidx.databinding.** { *; }
#-dontwarn org.json.**
#-keep class org.json** { *; }
#-keep public class org.simpleframework.**{ *; }
#-keep class org.simpleframework.xml.**{ *; }
#-keep class org.simpleframework.xml.core.**{ *; }
#-keep class org.simpleframework.xml.util.**{ *; }
#-dontwarn com.google.android.gms.**
#-keep class com.google.android.gms.** { *; }
#-keep class com.google.android.material.** { *; }
#-dontwarn org.simpleframework.**
#-keepattributes ElementList, Root
#-keepclassmembers class * {
#    @org.simpleframework.xml.* *;
#}
#-keep class org.spongycastle.** { *; }
#-keep class com.ecs.rdlibrary.request.** { *; }
#-keep class com.ecs.rdlibrary.response.** { *; }
#-keep class com.ecs.rdlibrary.utils.** { *; }
#-keep class com.ecs.rdlibrary.ECSBioCaptureActivity { *; }
#-keep class org.simpleframework.xml.** { *; }
#-keepattributes Exceptions, InnerClasses
#-keep class com.google.android.gms.location.LocationSettingsRequest$Builder { *; }
#-keepnames class ** { *; }
#-keepclassmembers class * {
#    @android.webkit.JavascriptInterface <methods>;
#}
#-keepattributes RuntimeVisibleAnnotations, RuntimeVisibleParameterAnnotations
#-keepattributes AnnotationDefault
#-keepclassmembers,allowshrinking,allowobfuscation interface * {
#    @retrofit2.http.* <methods>;
#}
#-dontwarn javax.annotation.**
#-dontwarn kotlin.Unit
#-dontwarn retrofit2.KotlinExtensions
#-dontwarn retrofit2.KotlinExtensions$*
#-if interface * { @retrofit2.http.* <methods>; }
#-keep,allowobfuscation interface <1>
#-if interface * { @retrofit2.http.* <methods>; }
#-keep,allowobfuscation interface * extends <1>
#-keep,allowobfuscation,allowshrinking class kotlin.coroutines.Continuation
#-if interface * { @retrofit2.http.* public *** *(...); }
#-keep,allowoptimization,allowshrinking,allowobfuscation class <3>
#-keep,allowobfuscation,allowshrinking class retrofit2.Response
#-adaptresourcefilenames okhttp3/internal/publicsuffix/PublicSuffixDatabase.gz
#-dontwarn org.codehaus.mojo.animal_sniffer.*
#-dontwarn okhttp3.internal.platform.**
#-dontwarn org.conscrypt.**
#-dontwarn org.bouncycastle.**
#-dontwarn org.openjsse.**
#-keep class * extends androidx.databinding.DataBinderMapper
#-keep class javax.xml.bind.annotation.** { *; }
#-dontwarn javax.xml.bind.annotation.**
#-keep class com.ecs.cdslxsds.ESignProcessorResponse { *; }
#-keep class org.xmlpull.** { *; }
##-dontwarn org.xmlpull.**
#-dontwarn org.xmlpull.v1.XmlPullParser
#-dontwarn android.content.res.XmlResourceParser
#
#-keep class com.emudhra.** { *; }
#-keep interface com.emudhra.** { *; }
#-keepclassmembers class com.emudhra.** {
#    native <methods>;
#}
#-dontwarn com.emudhra.**
#
#
## Jackson dataformat XML (used by emudhra at runtime via XmlMapper)
#-keep class com.fasterxml.jackson.** { *; }
#-keepnames class com.fasterxml.jackson.** { *; }
#-dontwarn com.fasterxml.jackson.**
#
## Woodstox - StAX implementation backing jackson-dataformat-xml.
## FactoryFinder uses Class.forName via META-INF/services lookup; the impl
## classes must not be obfuscated or shrunk away.
#-keep class com.ctc.wstx.** { *; }
#-keep class org.codehaus.stax2.** { *; }
#-dontwarn com.ctc.wstx.**
#-dontwarn org.codehaus.stax2.**
#
## StAX API surfaces referenced via reflection
#-keep class javax.xml.stream.** { *; }
#-dontwarn javax.xml.stream.**
#-keep class * implements javax.xml.stream.XMLInputFactory
#-keep class * implements javax.xml.stream.XMLOutputFactory
#-keep class * implements javax.xml.stream.XMLEventFactory
#
#-keepattributes Signature, *Annotation*, EnclosingMethod, InnerClasses

# Since kyc_workflow v2.0.31, all required rules are bundled under consumer-rules.pro for all SDKs. Partner applications will automatically consume these rules without requiring any additional manual configuration.
