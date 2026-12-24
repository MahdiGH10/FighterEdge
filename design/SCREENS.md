# Screens

All screens the harness can render, most important first: how often a fighter uses it, times how much it decides whether they train. The first five are the scope of this run.

171 states. Images: `design/before/<id>.png` (390x844 at 2x, dark, English). `design/before/variants/` has German and 360x640 at 200% text for the main screens.

Render one screen, from `fighter_edge/`:

```bash
flutter test test/design/render_test.dart --dart-define=SHOTS_DIR=../design/after --dart-define=ONLY=home_training_day
# options: SIZE=360x640 SCALE=2.0 LANG=de PAGES=3 SUFFIX=_de, see test/design/harness/config.dart
```

| # | Screen | Used | Source | States (image ids) | Reached from |
|---|---|---|---|---|---|
| 1 | Session player | mid-workout | `lib/screens/session_player_screen.dart` | session_player_running, session_player_warmup, session_player_last10, session_player_rest, session_player_paused, session_player_done | Train > Week > Start session |
| 2 | Home | most days | `lib/screens/dashboard_screen.dart` | home_training_day, home_first_week, home_done, home_rest_day, home_empty, home_fight_camp, home_fight_week, home_review_ready, home_read_only, home_unverified, home_not_saved, home_long_text | App start; Home tab |
| 3 | Round timer | mid-workout | `lib/screens/round_timer_screen.dart` | round_timer_idle, round_timer_running, round_timer_last10, round_timer_rest, round_timer_paused, round_timer_done | Train > Week > Tools > Round timer |
| 4 | Train, week | most days | `lib/screens/training_camp_screen.dart` | train_week, train_week_empty, train_week_done | Train tab |
| 5 | Finish sheet | mid-workout | `lib/screens/session_finish_sheet.dart` | session_finish_effort, session_finish_picked, session_finish_recap | Session player > Finish; Home > Log session; Train > Week > log a row |
| 6 | Reaction drill | mid-workout | `lib/screens/reaction_drill_screen.dart` | reaction_countdown, reaction_live, reaction_rest, reaction_paused, reaction_leave, reaction_finished | Train > Reaction > Start drill |
| 7 | Add food sheet | most days | `lib/features/edge_fuel/presentation/widgets/add_food_sheet.dart` | add_food_recent, add_food_empty, add_food_results, add_food_searching, add_food_offline, add_food_none, add_food_portion, add_food_scan_looking, add_food_scan_not_found, add_food_scan_offline, add_food_scan_denied, add_food_keyboard | Fuel > Log food |
| 8 | Drill sheet | most days | `lib/screens/drill_library_screen.dart` | drill_sheet, drill_locked | Train > Drills > a drill; session player > drill card |
| 9 | Fuel, today | most days | `lib/screens/nutrition_screen.dart` | fuel_today, fuel_empty, fuel_no_target, fuel_loading, fuel_error, fuel_long_text, fuel_meals, fuel_numbers_hidden, fuel_paused | Fuel tab |
| 10 | Manual food sheet | most days | `lib/features/edge_fuel/presentation/widgets/manual_food_sheet.dart` | manual_food, manual_food_macros, manual_food_error, manual_food_keyboard | Fuel > Log food > Enter macros manually |
| 11 | Profile | most days | `lib/screens/profile_screen.dart` | profile, profile_read_only, profile_long_text | Profile tab |
| 12 | Train, drills | most days | `lib/screens/drill_library_screen.dart` | drills, drills_free, drills_path, drills_browse, drills_saved_empty, drills_no_match | Train > Drills |
| 13 | Train, history | most days | `lib/screens/training_camp_screen.dart` | train_history, train_history_empty | Train > History |
| 14 | Train, reaction setup | most days | `lib/screens/reaction_drill_picker.dart` | reaction_picker, reaction_change | Train > Reaction |
| 15 | Weekly review | most days | `lib/features/weekly_review/presentation/weekly_review_screen.dart` | weekly_review, weekly_review_loading, weekly_review_error | Home > weekly review card (Sunday and Monday); notification |
| 16 | Weight tracker | most days | `lib/screens/weight_tracker_screen.dart` | weight, weight_empty, weight_add, weight_add_keyboard, weight_add_error, weight_delete | Profile > Weight tracker |
| 17 | First-week sheets | first run | `lib/screens/home_shell.dart` | day_one, tour, first_win, reminder_primer, consent_sheet | Shown over Home once, at their moment |
| 18 | Health data consent | first run | `lib/privacy/health_consent_screen.dart` | health_consent, health_consent_existing | Welcome > Build my plan |
| 19 | Log in | first run | `lib/screens/auth/login_screen.dart` | login, login_error, login_wrong | Start > I already have an account |
| 20 | Paywall | first run | `lib/screens/paywall_screen.dart` | paywall, paywall_no_trial, paywall_loading, paywall_unavailable, paywall_read_only, paywall_active | Plan ready > Start your free week; Profile > Upgrade; any locked feature |
| 21 | Plan ready | first run | `lib/screens/onboarding/plan_ready_view.dart` | plan_ready_guest, plan_ready_account | Setup > Start my plan |
| 22 | Setup questions | first run | `lib/screens/onboarding/onboarding_screen.dart` | setup_1_goal, setup_2_nutrition, setup_3_body, setup_3_body_empty, setup_3_body_error, setup_4_health, setup_4_health_error, setup_5_formula, setup_6_activity, setup_7_rhythm, setup_8_review, setup_loading | Health data consent > I agree |
| 23 | Sign up | first run | `lib/screens/auth/signup_screen.dart` | signup, signup_save_plan, signup_error | Plan ready > Save my plan; Log in > Create account |
| 24 | Start | first run | `lib/screens/auth/start_screen.dart` | start | First launch |
| 25 | Verify email | first run | `lib/screens/auth/verify_email_screen.dart` | verify_email, verify_email_blocking, verify_email_done | Home > confirm your email; blocks the app after a week |
| 26 | Welcome | first run | `lib/screens/onboarding/welcome_pages.dart` | welcome_1, welcome_2, welcome_3 | Start > Get started |
| 27 | App start | now and then | `lib/main.dart` | boot, boot_failed | Every launch |
| 28 | Barcode scanner | now and then | `lib/features/edge_fuel/presentation/barcode_scanner.dart` | barcode_scanner | Add food sheet > scan button |
| 29 | Change password | now and then | `lib/screens/change_password_sheet.dart` | change_password, change_password_keyboard | Settings > Change password |
| 30 | Delete account | now and then | `lib/screens/delete_account_flow.dart` | delete_account | Settings > Delete account |
| 31 | Email sign-in code | now and then | `lib/screens/auth/magic_link_screen.dart` | magic_link, magic_link_code | Log in > More ways > Email me a sign-in code (demo builds) |
| 32 | Fight setup | now and then | `lib/features/fight_camp/presentation/screens/fight_setup_screen.dart` | fight_setup, fight_setup_edit | Home > Add your next fight |
| 33 | Fight week | now and then | `lib/features/fight_camp/presentation/screens/fight_week_screen.dart` | fight_week, fight_week_hard, fight_week_before, fight_week_unsafe | Home > Fight week; weight path > Fight week plan |
| 34 | Forgot password | now and then | `lib/screens/auth/forgot_password_screen.dart` | forgot_password, forgot_password_sent | Log in > Forgot password? |
| 35 | Fuel plan | now and then | `lib/features/edge_fuel/presentation/screens/edge_fuel_plan_screen.dart` | fuel_plan, fuel_plan_empty | Fuel > View plan |
| 36 | Fuel setup | now and then | `lib/features/edge_fuel/presentation/screens/edge_fuel_setup_screen.dart` | fuel_setup_1_goal, fuel_setup_2_body, fuel_setup_3_health, fuel_setup_4_activity, fuel_setup_5_training, fuel_setup_6_food, fuel_setup_7_review, fuel_setup_loading | Fuel > set up your target; Fuel plan > Redo setup |
| 37 | Legal page | now and then | `lib/screens/legal_screen.dart` | legal_terms | Settings, sign-up and paywall links (when no web address is set) |
| 38 | Notification settings | now and then | `lib/screens/notifications/notification_settings_screen.dart` | notifications, notifications_blocked, notifications_lead, notifications_time, notifications_auto_pause | Settings > Notifications |
| 39 | Recipe | now and then | `lib/features/edge_fuel/presentation/screens/recipe_detail_screen.dart` | recipe_detail, recipe_locked | Recipes > a recipe |
| 40 | Recipes | now and then | `lib/features/edge_fuel/presentation/screens/recipe_library_screen.dart` | recipes, recipes_empty, recipes_no_match, recipes_loading, recipes_error | Fuel > Recipes (hidden until a recipe is published) |
| 41 | Settings | now and then | `lib/screens/settings_screen.dart` | settings, settings_language, settings_nutrition, settings_withdraw | Profile > Settings |
| 42 | Weight path | now and then | `lib/features/fight_camp/presentation/screens/fight_path_screen.dart` | fight_path, fight_path_unsafe, fight_path_no_weight | Home > fight countdown |
