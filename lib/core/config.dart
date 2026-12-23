/// Build switches that change what a build contains, not how it behaves.
///
/// The share build is the same app with a neutral first run, made for sending
/// to other people: `flutter build apk --dart-define=DAYFLOW_SHARE=true`.
/// Shown in Settings so a person can say which build they are running.
const String kAppVersion = '1.16.0 (23)';

const bool kShareBuild = bool.fromEnvironment('DAYFLOW_SHARE');
