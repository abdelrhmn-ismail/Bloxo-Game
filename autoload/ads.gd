extends Node
## Google AdMob manager (Poing Studios plugin v5.1.0).
##
## Features:
##   - Bottom adaptive banner on GameScreen (with reserved protective slot).
##   - Interstitial ad at natural Game Over breaks (Play Again / Home),
##     gated by game count + cooldown so it never annoys players.
##   - Voluntary Rewarded ad for +1 power-up (never post-loss Continue).
##   - UMP GDPR/UK privacy consent flow before initializing MobileAds.
##   - Automatic Google Test Unit IDs in debug builds so dev testing never
##     touches live ad units; real unit IDs in signed release builds.
##   - Graceful no-op on desktop/headless or when offline.

signal banner_state_changed
signal rewarded_ready_changed
signal interstitial_closed

# --- Real AdMob IDs (Bloxo: Block Puzzle Game - Android) --------------------
const APP_ID := "ca-app-pub-7239230279025057~8732344903"
const PROD_BANNER_ID := "ca-app-pub-7239230279025057/8633918770"
const PROD_INTERSTITIAL_ID := "ca-app-pub-7239230279025057/7417728382"
const PROD_REWARDED_ID := "ca-app-pub-7239230279025057/4381957776"

# --- Google Official Test Unit IDs (used automatically in debug builds) -----
const TEST_BANNER_ID := "ca-app-pub-3940256099942544/6300978111"
const TEST_INTERSTITIAL_ID := "ca-app-pub-3940256099942544/1033173712"
const TEST_REWARDED_ID := "ca-app-pub-3940256099942544/5224354917"

# --- Pacing rules (non-annoying) --------------------------------------------
const INTERSTITIAL_MIN_GAMES := 2       # games ended since last interstitial
const INTERSTITIAL_COOLDOWN_SEC := 120  # minimum 2 min between interstitials
const BANNER_MIN_SLOT_HEIGHT := 196.0   # reserved bottom bar (banner + gap)
const BANNER_GAP_HEIGHT := 36.0         # protective dark gap under power-ups

var _supported := false
var _initialized := false
var _consent_started := false
var _banner_wanted := false
var _banner_loaded := false
var _banner_height_units := 0.0

var _banner_view: AdView
var _interstitial_ad: InterstitialAd
var _interstitial_loader: InterstitialAdLoader
var _rewarded_ad: RewardedAd
var _rewarded_loader: RewardedAdLoader

var _interstitial_loading := false
var _rewarded_loading := false
var _pending_interstitial_cb: Callable = Callable()
var _pending_reward_cb: Callable = Callable()
var _reward_earned_this_show := false

var _games_since_interstitial := 0
var _last_interstitial_unix := 0.0


func _ready() -> void:
	_supported = OS.get_name() == "Android" and Engine.has_singleton("PoingGodotAdMob")
	if not _supported:
		return
	call_deferred("_start_consent_and_init")


func _exit_tree() -> void:
	_destroy_banner()
	_destroy_interstitial()
	_destroy_rewarded()


# --- Unit ID helpers --------------------------------------------------------

func banner_unit_id() -> String:
	return TEST_BANNER_ID if OS.is_debug_build() else PROD_BANNER_ID


func interstitial_unit_id() -> String:
	return TEST_INTERSTITIAL_ID if OS.is_debug_build() else PROD_INTERSTITIAL_ID


func rewarded_unit_id() -> String:
	return TEST_REWARDED_ID if OS.is_debug_build() else PROD_REWARDED_ID


# --- Public API -------------------------------------------------------------

func is_supported() -> bool:
	return _supported


func is_banner_loaded() -> bool:
	return _banner_loaded


## Height in game viewport units to reserve below the power-up bar on GameScreen.
## Always reserves a safe slot on Android (even while loading) so the board
## never jumps underneath the player's thumb.
func reserved_banner_height() -> float:
	if not _supported:
		return 0.0
	if _banner_loaded and _banner_height_units > 0.0:
		return maxf(BANNER_MIN_SLOT_HEIGHT, _banner_height_units + BANNER_GAP_HEIGHT)
	return BANNER_MIN_SLOT_HEIGHT


func set_banner_visible(visible: bool) -> void:
	_banner_wanted = visible
	if not _supported:
		return
	if visible:
		if not _initialized:
			return
		if _banner_view == null:
			_load_banner()
		else:
			_banner_view.show()
	else:
		if _banner_view != null:
			_banner_view.hide()


func notify_game_over() -> void:
	_games_since_interstitial += 1


func can_show_interstitial() -> bool:
	if not _supported or _interstitial_ad == null:
		return false
	if _games_since_interstitial < INTERSTITIAL_MIN_GAMES:
		return false
	var now := Time.get_unix_time_from_system()
	if _last_interstitial_unix > 0.0 and (now - _last_interstitial_unix) < INTERSTITIAL_COOLDOWN_SEC:
		return false
	return true


## Shows an interstitial if pacing + availability allow, then invokes `on_done`.
## Always invokes `on_done` immediately if no ad is ready or cooldown hasn't passed.
func show_interstitial(on_done: Callable) -> void:
	if not can_show_interstitial():
		if _initialized and _interstitial_ad == null:
			_load_interstitial()
		if on_done.is_valid():
			on_done.call()
		return
	_pending_interstitial_cb = on_done
	_games_since_interstitial = 0
	_last_interstitial_unix = Time.get_unix_time_from_system()
	Audio.set_ad_paused(true)
	_interstitial_ad.show()


func is_rewarded_ready() -> bool:
	return _supported and _rewarded_ad != null


## Shows a voluntary rewarded video ad. Calls `on_rewarded` only if the player
## finished watching and earned the reward; calls `on_closed` afterwards.
func show_rewarded(on_rewarded: Callable, on_closed: Callable = Callable()) -> bool:
	if not is_rewarded_ready():
		if _initialized and _rewarded_ad == null:
			_load_rewarded()
		return false
	_reward_earned_this_show = false
	_pending_reward_cb = on_rewarded
	_pending_interstitial_cb = on_closed
	var listener := OnUserEarnedRewardListener.new()
	listener.on_user_earned_reward = func(_item: RewardedItem) -> void:
		_reward_earned_this_show = true
		if _pending_reward_cb.is_valid():
			var cb := _pending_reward_cb
			_pending_reward_cb = Callable()
			cb.call_deferred()
	Audio.set_ad_paused(true)
	_rewarded_ad.show(listener)
	return true


## Re-opens the UMP privacy options form (for EEA/UK users when required).
func is_privacy_options_required() -> bool:
	if not _supported:
		return false
	return (UserMessagingPlatform.consent_information.get_privacy_options_requirement_status()
		== ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED)


func show_privacy_options() -> void:
	if not _supported:
		return
	UserMessagingPlatform.show_privacy_options_form(func(_err: FormError) -> void:
		pass)


# --- UMP Consent & MobileAds Initialization ---------------------------------

func _start_consent_and_init() -> void:
	if _consent_started:
		return
	_consent_started = true
	var params := ConsentRequestParameters.new()
	UserMessagingPlatform.consent_information.update(
		params,
		_on_consent_info_updated,
		func(_err: FormError) -> void:
			_init_mobile_ads())


func _on_consent_info_updated() -> void:
	var info := UserMessagingPlatform.consent_information
	if info.get_is_consent_form_available() and info.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
		UserMessagingPlatform.load_consent_form(
			func(form: ConsentForm) -> void:
				form.show(func(_err: FormError) -> void:
					_init_mobile_ads()),
			func(_err: FormError) -> void:
				_init_mobile_ads())
	else:
		_init_mobile_ads()


func _init_mobile_ads() -> void:
	if _initialized:
		return
	_initialized = true
	var init_listener := OnInitializationCompleteListener.new()
	init_listener.on_initialization_complete = func(_status: InitializationStatus) -> void:
		_on_mobile_ads_ready()
	var config := RequestConfiguration.new()
	MobileAds.set_request_configuration(config)
	MobileAds.initialize(init_listener)


func _on_mobile_ads_ready() -> void:
	if _banner_wanted and _banner_view == null:
		_load_banner()
	_load_interstitial()
	_load_rewarded()


# --- Banner -----------------------------------------------------------------

func _load_banner() -> void:
	if not _supported or _banner_view != null:
		return
	var ad_size := AdSize.get_current_orientation_anchored_adaptive_banner_ad_size(AdSize.FULL_WIDTH)
	_banner_view = AdView.new(banner_unit_id(), ad_size, AdPosition.BOTTOM)
	var listener := AdListener.new()
	listener.on_ad_loaded = func() -> void:
		_banner_loaded = true
		_update_banner_height_units()
		if not _banner_wanted and _banner_view != null:
			_banner_view.hide()
		banner_state_changed.emit()
	listener.on_ad_failed_to_load = func(_err: LoadAdError) -> void:
		_banner_loaded = false
		banner_state_changed.emit()
	_banner_view.ad_listener = listener
	_banner_view.load_ad(AdRequest.new())


func _update_banner_height_units() -> void:
	if _banner_view == null:
		return
	var px := float(_banner_view.get_height_in_pixels())
	var screen_h := float(DisplayServer.screen_get_size().y)
	var view_h := get_viewport().get_visible_rect().size.y
	if px > 0.0 and screen_h > 0.0 and view_h > 0.0:
		_banner_height_units = px * (view_h / screen_h)


func _destroy_banner() -> void:
	if _banner_view != null:
		_banner_view.destroy()
		_banner_view = null
	_banner_loaded = false


# --- Interstitial -----------------------------------------------------------

func _load_interstitial() -> void:
	if not _supported or _interstitial_loading or _interstitial_ad != null:
		return
	_interstitial_loading = true
	if _interstitial_loader == null:
		_interstitial_loader = InterstitialAdLoader.new()
	var cb := InterstitialAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: InterstitialAd) -> void:
		_interstitial_loading = false
		_interstitial_ad = ad
		_wire_interstitial_callbacks()
	cb.on_ad_failed_to_load = func(_err: LoadAdError) -> void:
		_interstitial_loading = false
		_schedule_retry(_load_interstitial, 25.0)
	_interstitial_loader.load(interstitial_unit_id(), AdRequest.new(), cb)


func _wire_interstitial_callbacks() -> void:
	if _interstitial_ad == null:
		return
	var fsc := FullScreenContentCallback.new()
	fsc.on_ad_dismissed_full_screen_content = func() -> void:
		Audio.set_ad_paused(false)
		_destroy_interstitial()
		_load_interstitial()
		_finish_fullscreen_callback()
		interstitial_closed.emit()
	fsc.on_ad_failed_to_show_full_screen_content = func(_err: AdError) -> void:
		Audio.set_ad_paused(false)
		_destroy_interstitial()
		_load_interstitial()
		_finish_fullscreen_callback()
	_interstitial_ad.full_screen_content_callback = fsc


func _destroy_interstitial() -> void:
	if _interstitial_ad != null:
		_interstitial_ad.destroy()
		_interstitial_ad = null


# --- Rewarded ---------------------------------------------------------------

func _load_rewarded() -> void:
	if not _supported or _rewarded_loading or _rewarded_ad != null:
		return
	_rewarded_loading = true
	if _rewarded_loader == null:
		_rewarded_loader = RewardedAdLoader.new()
	var cb := RewardedAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: RewardedAd) -> void:
		_rewarded_loading = false
		_rewarded_ad = ad
		_wire_rewarded_callbacks()
		rewarded_ready_changed.emit()
	cb.on_ad_failed_to_load = func(_err: LoadAdError) -> void:
		_rewarded_loading = false
		rewarded_ready_changed.emit()
		_schedule_retry(_load_rewarded, 25.0)
	_rewarded_loader.load(rewarded_unit_id(), AdRequest.new(), cb)


func _wire_rewarded_callbacks() -> void:
	if _rewarded_ad == null:
		return
	var fsc := FullScreenContentCallback.new()
	fsc.on_ad_dismissed_full_screen_content = func() -> void:
		Audio.set_ad_paused(false)
		_destroy_rewarded()
		rewarded_ready_changed.emit()
		_load_rewarded()
		_pending_reward_cb = Callable()
		_finish_fullscreen_callback()
	fsc.on_ad_failed_to_show_full_screen_content = func(_err: AdError) -> void:
		Audio.set_ad_paused(false)
		_destroy_rewarded()
		rewarded_ready_changed.emit()
		_load_rewarded()
		_pending_reward_cb = Callable()
		_finish_fullscreen_callback()
	_rewarded_ad.full_screen_content_callback = fsc


func _destroy_rewarded() -> void:
	if _rewarded_ad != null:
		_rewarded_ad.destroy()
		_rewarded_ad = null


# --- Helpers ----------------------------------------------------------------

func _finish_fullscreen_callback() -> void:
	if _pending_interstitial_cb.is_valid():
		var cb := _pending_interstitial_cb
		_pending_interstitial_cb = Callable()
		cb.call_deferred()


func _schedule_retry(method: Callable, seconds: float) -> void:
	if not is_inside_tree():
		return
	var timer := get_tree().create_timer(seconds)
	timer.timeout.connect(func() -> void:
		if is_inside_tree():
			method.call())
