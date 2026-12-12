class_name StoreActions
extends RefCounted
## "Share" and "Rate" buttons in Settings.
##   share_game(): Android's share sheet (WhatsApp, Messenger, mail...) with a
##                 ready message + the Play link. Elsewhere: opens the Play page.
##   rate_game():  opens Bloxo in the Play Store app (or the web page).

const PACKAGE := "com.abdelrhmnismail.bloxo"
const WEB_URL := "https://play.google.com/store/apps/details?id=" + PACKAGE
const MARKET_URL := "market://details?id=" + PACKAGE


static func share_game() -> void:
	var text := "%s\n%s" % [Lang.t("SHARE_MESSAGE"), WEB_URL]
	if not _android_share(text, Lang.t("SHARE")):
		OS.shell_open(WEB_URL)


static func rate_game() -> void:
	if OS.get_name() != "Android" or OS.shell_open(MARKET_URL) != OK:
		OS.shell_open(WEB_URL)


## Opens the system share sheet through JNI. Only static Java methods are
## used (Intent.parseUri / Intent.createChooser), so no plugin is needed.
static func _android_share(text: String, title: String) -> bool:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return false
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var intent_class := JavaClassWrapper.wrap("android.content.Intent")
	var uri_class := JavaClassWrapper.wrap("android.net.Uri")
	if activity == null or intent_class == null or uri_class == null:
		return false
	var uri := "intent:#Intent;action=android.intent.action.SEND;type=text/plain;S.android.intent.extra.TEXT=%s;end" \
		% uri_class.encode(text)
	var send = intent_class.parseUri(uri, 0)
	if send == null:
		return false
	var chooser = intent_class.createChooser(send, title)
	if chooser == null:
		return false
	activity.startActivity(chooser)
	return JavaClassWrapper.get_exception() == null
