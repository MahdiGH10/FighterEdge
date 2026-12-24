# Layout matrix

171 screen states x 18 setups (size, text scale, language) = 3078 checks.

- States with a problem: 4
- Failed checks (state + setup): 17
- Problems in all: 17

## By place in the code

| Place | Problem | Times | States |
|---|---|---|---|
| `lib/screens/settings_screen.dart:398` | A RenderFlex overflowed by N pixels on the bottom. | 9 | settings_nutrition |
| `lib/privacy/consent_sheet.dart:46` | A RenderFlex overflowed by N pixels on the bottom. | 4 | consent_sheet |
| `lib/features/edge_fuel/presentation/screens/recipe_detail_screen.dart:202` | A RenderFlex overflowed by N pixels on the bottom. | 2 | recipe_locked |
| `lib/screens/settings_screen.dart:525` | A RenderFlex overflowed by N pixels on the bottom. | 2 | settings_language |

## Every problem

### consent_sheet

- 360x640 @2.0 en: A RenderFlex overflowed by 246 pixels on the bottom. (`lib/privacy/consent_sheet.dart:46`)
- 390x844 @2.0 en: A RenderFlex overflowed by 60 pixels on the bottom. (`lib/privacy/consent_sheet.dart:46`)
- 360x640 @2.0 de: A RenderFlex overflowed by 414 pixels on the bottom. (`lib/privacy/consent_sheet.dart:46`)
- 390x844 @2.0 de: A RenderFlex overflowed by 60 pixels on the bottom. (`lib/privacy/consent_sheet.dart:46`)

### recipe_locked

- 360x640 @2.0 en: A RenderFlex overflowed by 90 pixels on the bottom. (`lib/features/edge_fuel/presentation/screens/recipe_detail_screen.dart:202`)
- 360x640 @2.0 de: A RenderFlex overflowed by 90 pixels on the bottom. (`lib/features/edge_fuel/presentation/screens/recipe_detail_screen.dart:202`)

### settings_language

- 360x640 @2.0 en: A RenderFlex overflowed by 59 pixels on the bottom. (`lib/screens/settings_screen.dart:525`)
- 360x640 @2.0 de: A RenderFlex overflowed by 95 pixels on the bottom. (`lib/screens/settings_screen.dart:525`)

### settings_nutrition

- 360x640 @1.3 en: A RenderFlex overflowed by 56 pixels on the bottom. (`lib/screens/settings_screen.dart:398`)
- 360x640 @2.0 en: A RenderFlex overflowed by 351 pixels on the bottom. (`lib/screens/settings_screen.dart:398`)
- 390x844 @2.0 en: A RenderFlex overflowed by 198 pixels on the bottom. (`lib/screens/settings_screen.dart:398`)
- 430x932 @2.0 en: A RenderFlex overflowed by 113 pixels on the bottom. (`lib/screens/settings_screen.dart:398`)
- 360x640 @1.3 de: A RenderFlex overflowed by 104 pixels on the bottom. (`lib/screens/settings_screen.dart:398`)
- 360x640 @2.0 de: A RenderFlex overflowed by 433 pixels on the bottom. (`lib/screens/settings_screen.dart:398`)
- 390x844 @1.3 de: A RenderFlex overflowed by 23 pixels on the bottom. (`lib/screens/settings_screen.dart:398`)
- 390x844 @2.0 de: A RenderFlex overflowed by 306 pixels on the bottom. (`lib/screens/settings_screen.dart:398`)
- 430x932 @2.0 de: A RenderFlex overflowed by 257 pixels on the bottom. (`lib/screens/settings_screen.dart:398`)

