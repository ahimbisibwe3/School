# The local-notifications plugin stores scheduled alarms with Gson; shrinking
# would strip the classes it reads back after a restart.
-keep class com.dexterous.flutterlocalnotifications.** { *; }
