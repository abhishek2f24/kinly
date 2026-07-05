# Family Hub UI/UX TODO: TimeTree-Quality Redesign

Date: 2026-07-05

Goal: make Family Hub feel as clean, intentional, and emotionally polished as TimeTree while keeping Family Hub's stronger family-operations direction: calendar + event coordination + tasks + shopping + expenses.

This is a design/implementation TODO, not a feature roadmap. It focuses on look, feel, layout, interaction quality, and UX flow.

## Reference Screens Reviewed

Family Hub current screenshots:
- Sign in
- Family Calendar month view with overflow
- Today dashboard
- Tasks list
- More screen

TimeTree reference screenshots:
- Welcome / create or join calendar
- Register account
- Edit profile
- Select calendar purpose
- Role selection
- Invite members
- Month calendar
- Album empty state
- Event/memo creation screens

## Current Verdict

Family Hub is now cleaner than a default Flutter scaffold, but it does not yet look like a premium shared calendar app.

Main issues:
- The UI feels heavy: large cards, thick bottom nav area, chunky segmented controls.
- Calendar screen has a visible bottom overflow bug.
- Auth/onboarding lacks emotion, illustration, and brand promise.
- Calendar layout is inside a card, while TimeTree lets the calendar own the whole screen.
- Empty states feel functional, not delightful.
- Form flows are generic Flutter dialogs/fields, not fast calendar-native creation flows.
- Typography scale is inconsistent: headings are bold, but screens lack refined hierarchy.
- Icons are generic Material symbols; TimeTree uses clear custom-feeling iconography and illustration.
- Navigation does not yet have TimeTree's center-add mental model.

Target state:
- Minimal, bright, confident calendar-first UI.
- More whitespace, fewer bordered surfaces.
- A large, readable month grid that fills the screen.
- Friendly illustrated onboarding.
- Bottom-pinned primary actions.
- Center Add action as the main creation affordance.
- Event creation feels like TimeTree: title-first, row-based settings, quick chips for optional modules.
- Family Hub differentiator: event detail is a coordination hub with discussion + checklist + shopping/expense links later.

## External Tools / Packages

No MCP is required to write or execute this UI/UX TODO.

Recommended Flutter packages before implementation:
- `google_fonts`: use a softer premium font such as `Inter`, `Nunito Sans`, or `Plus Jakarta Sans`.
- `flutter_animate`: subtle entrance, sheet, card, and success animations.
- `phosphor_flutter` or `lucide_icons_flutter`: cleaner icon set than default Material icons.
- `flutter_svg`: if we add custom onboarding illustrations as SVG assets.
- `lottie`: optional only if we add lightweight animated empty states; do not overuse.

Keep:
- `table_calendar` for now, but style it heavily. Replace later only if month-cell control blocks us.

Optional design workflow:
- Figma or Pencil MCP can help if we want high-fidelity screen specs before coding. Not required for the TODO.

## Global Design System TODO

### DS-001: Typography System

Priority: P0

Problem:
Family Hub currently uses default-ish typography. TimeTree uses bold, confident headings, soft body text, and clear form labels.

TODO:
- Add `google_fonts`.
- Use one font family across the app. Recommended: `Nunito Sans` for warm family feel, or `Inter` for crisp premium utility.
- Define text roles:
  - Display: 34-38, w800/w900, used sparingly.
  - Screen title: 28-32, w800/w900.
  - Section title: 18-20, w800.
  - Body: 15-16, w500.
  - Metadata: 13-14, w500, muted.
  - Button: 16-17, w800, letter spacing 0.2.
- Remove accidental overlarge body text inside cards.

Done criteria:
- Every screen uses consistent text sizes.
- No title/body/label feels like Flutter default.

### DS-002: Color System

Priority: P0

Problem:
The current app uses teal/ink/off-white, but the palette is not yet disciplined. TimeTree is white + emerald + black + soft greys.

TODO:
- Use a mostly white background for primary calendar/auth/onboarding screens.
- Keep warm off-white only for utility surfaces, not everywhere.
- Define:
  - Brand green: `#32CC8A` or close.
  - Deep ink: `#171D1C`.
  - Muted text: `#8A8F8D`.
  - Hairline divider: `#EEF0EF`.
  - Soft field: `#F8F8F8`.
  - Disabled green: brand green at 35-45% opacity.
- Use member colors only for calendar events and avatars.
- Avoid teal overload; green should be command/action identity, not every icon.

Done criteria:
- Screens look bright, not beige/heavy.
- Green is used for primary actions and selected states only.

### DS-003: Surface / Card Rules

Priority: P0

Problem:
Family Hub uses many cards. TimeTree uses large white open layouts and only uses containers when grouping inputs or list rows.

TODO:
- Remove cards around the main calendar.
- Use cards only for:
  - grouped settings rows
  - dashboard modules
  - More menu rows
  - event detail sections
- Reduce card borders. Prefer white surface + very subtle shadow or hairline.
- Use 20-24 radius for large grouped input sections.
- Use 14-18 radius for list rows.

Done criteria:
- Calendar screen feels open.
- Cards no longer create stacked-box fatigue.

### DS-004: Icon System

Priority: P1

Problem:
Material icons make the UI feel generic.

TODO:
- Choose one icon family, preferably Phosphor or Lucide.
- Replace bottom nav icons.
- Replace auth/onboarding icons with illustrations or custom SVGs.
- Use line icons with 2px stroke for navigation/actions.
- Reserve filled icons for selected tab or primary action.

Done criteria:
- Bottom nav and actions feel designed, not default.

### DS-005: Motion System

Priority: P1

TODO:
- Add `flutter_animate`.
- Use 180-240 ms easeOut for list/card entrance.
- Use 250-320 ms for bottom sheet creation flows.
- Add press scale to primary buttons and center Add button.
- Add subtle fade/slide when switching month/today/week.
- Respect reduced motion.

Done criteria:
- Motion improves orientation and perceived polish, but never feels busy.

## Navigation TODO

### NAV-001: Replace Current Bottom Nav With TimeTree-Like Center Add

Priority: P0

Current:
Family Hub bottom nav has Calendar, Today, Activity, Tasks, More. It is clean but generic.

TimeTree pattern:
Events, Album, center Add, Activity, Memo. Add is the emotional center.

Family Hub target:
- Calendar
- Today
- Add
- Activity
- More

Tasks should move into Today/More, or show as a Today section, not a permanent top-level tab.

TODO:
- Make Add a centered circular black/ink button.
- On tap, open creation action sheet:
  - Event
  - Task
  - Shopping item
  - Expense
  - Memo/Note later
- Keep Calendar first.
- Keep Today second.
- Move Tasks into Today module and More screen.
- Make bottom nav height match mobile conventions and avoid crowding.

Done criteria:
- Main creation action is always obvious.
- Bottom nav resembles a premium calendar app, not a generic productivity app.

### NAV-002: Fix Safe Area and Overflow Handling

Priority: P0

Current issue:
Calendar empty state overflows by 22px above bottom navigation.

TODO:
- Audit every screen with Android gesture/nav bar and bottom nav.
- Use `SafeArea` and bottom padding from `MediaQuery`.
- Ensure scrollable content never sits under nav/FAB.
- Calendar empty state should shrink gracefully on small screens.

Done criteria:
- No yellow/black overflow stripes on any core screen.

## Auth and Onboarding TODO

### AUTH-001: Redesign Sign In Screen

Priority: P0

Current:
Too much dead space. Branding is a simple home icon. The screen feels unfinished.

TimeTree pattern:
Clean spacing, bold title, large comfortable fields, bottom-pinned actions, clear alternative auth.

TODO:
- Replace plain home icon with Family Hub illustration or logo lockup.
- Add one-line value prop: "Plan the week together."
- Move form higher; reduce empty vertical void.
- Use rounded filled fields with no heavy outline.
- Add password visibility toggle.
- Add "Forgot password?"
- Add Apple/Google auth placeholders if planned, or omit until real.
- Make primary button full-width bottom-ish, not small centered.
- Add sign-up link as secondary text.

Done criteria:
- Sign in feels like a real app entry, not a scaffold form.

### AUTH-002: Redesign Sign Up / Register Account

Priority: P0

TimeTree reference:
Register account screen has:
- close icon
- "Later"
- centered bold title
- grouped fields
- password visibility icons
- live password requirements
- full-width green submit
- Apple/Google alternatives

TODO:
- Add confirm password.
- Add live password checklist.
- Add show/hide password buttons.
- Add full-width submit button.
- Add account provider buttons only if implemented.
- Add top-left close/back, top-right later only if skip is supported.

Done criteria:
- Sign-up has trust and quality equal to TimeTree reference.

### ONB-001: Welcome Create / Join Flow

Priority: P0

Current:
Create family / join family exists but uses basic icon and dialog.

TimeTree reference:
Large friendly illustration, "Welcome to TimeTree", full-width Create button, outline Join button.

TODO:
- Create welcome screen:
  - large custom illustration
  - title: "Welcome to Family Hub"
  - primary: "Create family calendar"
  - secondary: "Join invited family"
- Replace create dialog with full-screen/bottom-sheet flow.
- Replace "family space" copy with calendar language.

Done criteria:
- First-run experience feels warm and confident.

### ONB-002: Calendar Purpose Selection

Priority: P1

TimeTree reference:
Purpose list with illustrated tiles: Family, Personal, Relationship, Work, Friends, School events, Group, etc.

Family Hub target:
Use this to personalize setup and future templates.

TODO:
- Add purpose screen:
  - Family
  - Couple
  - Caregiving
  - School / Kids
  - Roommates
  - Team / Work
  - Other
- Each row has colorful illustration tile, title, short copy.
- Bottom-pinned "Create calendar" disabled until selection.

Done criteria:
- Onboarding has a strategic product moment, not just a database setup.

### ONB-003: Role Selection

Priority: P1

TimeTree reference:
Role selection with large selectable rows and skip.

TODO:
- Add optional role screen after family creation/join:
  - Parent / Guardian
  - Partner
  - Child
  - Grandparent
  - Other
- Use role to personalize suggestions and member labels.
- Do not confuse role with permission role unless mapped clearly.

Done criteria:
- User understands why role is asked.

### ONB-004: Invite Members Moment

Priority: P0

TimeTree reference:
Large invite illustration, clear "Send invitation", "Close", guidance copy.

TODO:
- Replace current invite-code card with a full invite moment after calendar creation.
- Show:
  - illustration
  - "Invite your family"
  - explanation: "Send a link. They tap Join. You're connected."
  - primary share invite button
  - secondary copy code
  - close/skip
- Later: deep link invite.

Done criteria:
- Invite feels like part of onboarding, not buried in settings.

## Calendar Screen TODO

### CAL-001: Make Calendar Full-Screen, Not Card-Based

Priority: P0

Current:
Calendar sits inside a rounded card with gradient behind it. It looks pretty but wastes space and causes overflow.

TimeTree reference:
Calendar owns the whole screen. Header is compact. Grid cells are spacious and open.

TODO:
- Remove outer calendar card.
- Use white full background.
- Header:
  - small calendar avatar/icon left
  - "July 2026" title with dropdown
  - calendar type/subtitle below
  - favorite/filter/grid icons right if needed
- Weekday row fixed under header.
- Month grid fills remaining vertical space above bottom nav.
- Selected day gets a colored circle or soft vertical highlight.

Done criteria:
- Month calendar is the dominant visual object.

### CAL-002: Replace Segmented Month/Today/Week Control

Priority: P1

Current:
Segmented control takes too much vertical space and feels like settings UI.

TODO:
- Use a compact calendar mode selector in header/dropdown.
- Or bottom-left Events tab style similar to TimeTree.
- Today should be accessible via header button or tap current date.

Done criteria:
- Top of calendar feels light.

### CAL-003: Calendar Cell Design

Priority: P0

TODO:
- Make cell height stable and generous.
- Use hairline row separators only if needed.
- Show event bars/chips inside cells, not just dots.
- Use Sunday/holiday color subtly.
- Use disabled muted color for previous/next month.
- Selected day should be clearly visible but not oversized.
- Today should be distinct from selected day.

Done criteria:
- Month view remains readable even with several events.

### CAL-004: Empty Calendar State

Priority: P0

Current:
"Open day" empty state overflows and sits awkwardly.

TODO:
- On empty selected day, show small inline prompt below calendar or bottom sheet:
  - "No plans on July 5"
  - "Add event"
- Do not use a huge centered empty state inside the month screen.
- Avoid icon taking too much height.

Done criteria:
- Empty states never break layout.

### CAL-005: Calendar Tutorial Bubble

Priority: P2

TimeTree reference:
Green callout: "Member invitations can be done here."

TODO:
- Add first-run coach marks:
  - invite members
  - add event
  - switch calendar
- Store dismissed locally.

Done criteria:
- New users learn without reading a manual.

## Event Creation TODO

### EVT-001: Replace AlertDialog With Full-Screen / Sheet Creation

Priority: P0

Current:
Event creation is a generic dialog.

TimeTree reference:
Event creation is a clean full-screen form:
- big title placeholder
- rows for all-day/start/end
- save as memo
- color
- participants
- reminder
- quick chips: repeat, location, URL, note, to-do list, files

TODO:
- Create `EventEditorScreen` or full-height bottom sheet.
- Top bar: back/close left, Save right.
- Huge "Title" field.
- Row-based settings:
  - All-day toggle
  - Start date/time
  - End date/time
  - Repeat
  - Reminder
  - Calendar/color
  - Participants
- Add quick chips:
  - Location
  - URL
  - Note
  - To-Do List
  - Files placeholder disabled/premium later
- Keyboard should not cover controls.

Done criteria:
- Event creation visually resembles TimeTree quality and is faster than current dialog.

### EVT-002: Save Button State

Priority: P0

TODO:
- Save disabled until title is non-empty.
- Disabled style: green at low opacity.
- Loading state on save.
- Error state inline/snackbar.

Done criteria:
- User always understands why save cannot be tapped.

### EVT-003: Add End Time and All-Day UX

Priority: P1

Current:
Only date + optional time.

TODO:
- UI should support start/end even if backend migration is later.
- If backend not ready, create TODO placeholder clearly.
- All-day toggle hides time rows.

Done criteria:
- Design no longer feels like a toy calendar.

### EVT-004: Quick Add Action Sheet

Priority: P0

TODO:
- Center Add opens:
  - Event
  - Task
  - Shopping item
  - Expense
  - Checklist / Memo later
- Use icons and short subtitles.
- Animate from center add button.

Done criteria:
- Creation feels unified and fast.

## Event Detail TODO

### EVD-001: Event Detail as Coordination Hub

Priority: P0

Current:
Improved sheet exists with details, discussion, checklist.

TODO:
- Polish visual hierarchy:
  - color rail or top accent
  - title
  - date/time
  - participant avatars
  - reminder/repeat chips
- Sections:
  - Checklist
  - Discussion
  - Notes
  - Attachments placeholder
- Composer pinned only when discussion is visible or always bottom with context.

Done criteria:
- Event detail feels like the heart of the product.

### EVD-002: Comments Styling

Priority: P1

TODO:
- Use chat-like bubbles or clean comment rows.
- Show avatar, name, relative time.
- Add long-press/delete own comment.
- Add empty discussion copy.

Done criteria:
- Comments feel intentional, not a plain list.

### EVD-003: Checklist Styling

Priority: P1

TODO:
- Checklist items should be compact and tappable.
- Use custom check circles, not default checkbox if possible.
- Add inline "Add item" row.
- Completed items fade/strike softly.

Done criteria:
- Checklist feels native to event, not bolted on.

## Today Dashboard TODO

### TODAY-001: Redesign as Agenda, Not Cards Stack

Priority: P1

Current:
Today screen is a stack of large cards. It is functional but heavy.

TODO:
- Convert to "Today" agenda:
  - greeting/header
  - timeline of today's events/tasks
  - compact modules below for shopping/expenses/activity
- Reduce card height.
- Use one-line summaries and clear icons.
- Activity should be a feed, not a full card with clipped content.

Done criteria:
- Today screen is scannable in 5 seconds.

### TODAY-002: Card Density

Priority: P1

TODO:
- Reduce vertical padding.
- Use section headers outside cards.
- Limit each module to 2-3 rows.
- Add "View all" secondary action.

Done criteria:
- No card feels like it wastes space.

## Tasks Screen TODO

### TASK-001: Fix Text Overflow and List Density

Priority: P0

Current:
Long task titles/notes risk clipping behind FAB and right edge.

TODO:
- Use card/list row with constrained trailing priority marker.
- Wrap subtitle safely.
- Add bottom padding for nav + FAB.
- Use priority pill or slim color rail instead of red dot floating at far right.
- Completed recurring generated tasks should not flood the screen without grouping/filtering.

Done criteria:
- Long task text never clips.

### TASK-002: Task Filters

Priority: P1

TODO:
- Add chips:
  - Today
  - Upcoming
  - Completed
  - Assigned to me
- Default to incomplete/current tasks.

Done criteria:
- Tasks screen is not overwhelmed by completed recurring history.

## More / Settings TODO

### MORE-001: More Screen Polish

Priority: P1

Current:
More screen is decent, probably the cleanest Family Hub screen.

TODO:
- Slightly reduce row height.
- Make icons consistent with global icon family.
- Add future disabled rows:
  - Calendar settings
  - Notifications
  - Import calendar
  - Help
- Use grouped sections if list grows.

Done criteria:
- More feels like a product settings hub, not a leftover area.

### PROF-001: Edit Profile Screen

Priority: P1

TimeTree reference:
Large avatar, edit button, grouped fields, bottom-pinned save.

TODO:
- Add real profile edit screen instead of simple change-name dialog.
- Include avatar placeholder, display name, role, color, birthday optional.
- Bottom-pinned Save button.

Done criteria:
- Profile management feels premium.

## Invite UX TODO

### INV-001: Invite Screen Redesign

Priority: P0

Current:
Invite code lives in settings.

TimeTree reference:
Large invitation illustration, simple steps, primary send button.

TODO:
- Create dedicated Invite Members screen.
- Show:
  - illustration
  - invite code
  - copy code
  - share link/button
  - simple explanation
- Add "Close" secondary action.
- Later: real deep link.

Done criteria:
- Inviting family is joyful and obvious.

## Empty States TODO

### EMPTY-001: Illustration Language

Priority: P1

TimeTree reference:
Album empty state uses big beautiful photo collage and emotional copy.

TODO:
- Create 5 illustration/empty-state assets:
  - Welcome/create calendar
  - Empty day
  - Invite family
  - Empty tasks
  - Empty shopping
- Use consistent style: friendly, simple, green accent, human/family-oriented.
- Use SVG or PNG assets.

Done criteria:
- Empty states sell the product instead of apologizing for no data.

### EMPTY-002: Empty State Copy

Priority: P1

TODO:
- Replace generic copy:
  - "No events." -> "Nothing planned here yet."
  - "No tasks yet." -> "Start with one small thing."
  - "Nothing has happened yet." -> "Changes from your family will appear here."
- Include one clear action where relevant.

Done criteria:
- Empty states feel warm and helpful.

## Form System TODO

### FORM-001: Replace Dialogs With Sheets/Screens

Priority: P0

Screens to replace:
- Task form dialog
- Shopping form dialog
- Expense form dialog
- Event form dialog
- Change display name dialog

TODO:
- Use bottom sheets for short forms.
- Use full-screen editor for event creation.
- Use grouped fields like TimeTree.
- Use full-width bottom-pinned save where appropriate.

Done criteria:
- No core creation flow feels like default Flutter AlertDialog.

### FORM-002: Input Styling

Priority: P1

TODO:
- Soft filled fields, no heavy outlines.
- Labels above grouped fields where useful.
- Use row cells for settings-like values.
- Add field-specific icons only when helpful.

Done criteria:
- Forms feel like polished mobile UX.

## Implementation Order

### Sprint 1: Fix Broken/Visible Quality Issues

1. Fix calendar overflow.
2. Remove calendar card and make month grid full-screen.
3. Replace bottom nav with center Add.
4. Move Tasks out of primary nav.
5. Add quick add action sheet.
6. Reduce Today card density.

Exit criteria:
- App no longer has visible overflow.
- Main navigation feels calendar-native.

### Sprint 2: Auth + Onboarding Polish

1. Redesign sign in.
2. Redesign sign up with password checklist.
3. Build Welcome create/join screen.
4. Build calendar purpose selection.
5. Build invite members screen.

Exit criteria:
- First-run experience feels comparable to TimeTree screenshots.

### Sprint 3: Event Creation Rebuild

1. Replace event dialog with full-screen editor.
2. Add title-first layout.
3. Add start/end/all-day UI.
4. Add reminder/repeat/location/note/checklist chips.
5. Add polished save state.

Exit criteria:
- Event creation is visually and functionally the best flow in the app.

### Sprint 4: Event Detail + Tasks Polish

1. Refine event detail visual hierarchy.
2. Restyle comments.
3. Restyle checklist.
4. Fix task text overflow/density.
5. Add task filters.

Exit criteria:
- Coordination hub feels differentiated and reliable.

### Sprint 5: Global Design System

1. Add Google font.
2. Replace icon family.
3. Add motion tokens.
4. Add empty-state illustrations.
5. Audit every screen for spacing, typography, safe area, and tap targets.

Exit criteria:
- App no longer feels like styled Flutter components.

## Acceptance Checklist

Before calling UI "TimeTree-quality":
- No overflow on Android small screen.
- Calendar fills screen elegantly.
- Bottom nav has center Add.
- Onboarding has illustration-led welcome/create/join.
- Event creation is not an AlertDialog.
- All primary buttons are full-width or clearly placed.
- Empty states have designed illustration/copy/action.
- Typography is consistent.
- Navigation icons feel cohesive.
- Forms use grouped mobile patterns.
- Screens pass 200% text scale without layout breakage.
- No text is hidden behind FAB or bottom nav.
- `flutter analyze` clean.
- `flutter test` passing.
- Manual device QA screenshots taken for:
  - Sign in
  - Welcome/create/join
  - Calendar
  - Today
  - Event creation
  - Event detail
  - Tasks
  - More

## Honest Target Score

If all TODOs in Sprint 1-3 are completed well:
- UI/UX score can move from roughly 55-60 to 75.

If Sprint 4-5 are completed with real illustrations, better icons, motion, and device QA:
- UI/UX can reach 85.

This score is UI/UX only. Product readiness still depends on production systems like notifications, timezone-safe events, offline behavior, and calendar sync.
