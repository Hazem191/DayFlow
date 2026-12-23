/// One place for the "should the end of a session make a sound" rule, so the
/// timer and the Settings switch cannot disagree.
const String focusSoundSettingKey = 'focus_sound';

bool focusSoundEnabled(Map<String, String> settings) =>
    settings[focusSoundSettingKey] != '0';
