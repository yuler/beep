# Beep Up (iOS) prototype

Layout board for the iOS client. Open `index.html` in a browser. There is one design (grouped cards); each row lays out the states of one screen.

## Decisions

- **Login** uses device authorization. Tapping login opens the verification page with the code pre-filled. The waiting screen offers "Open page" and "Copy link"; the copied link is for a desktop browser that is already signed in. The app polls when it returns to the foreground, and the approval page returns to the app through a Universal Link. After approval the app asks for notification permission and registers the APNs token. The server field is folded under "Advanced".
- **No tab bar.** The home screen is the only page. A glass avatar at the top left opens "Me" as a sheet. A glass `⋯` at the top right opens a menu with Select, Mark all as read, and Settings. A glass search field sits at the bottom.
- **Home** groups deliveries by beep in cards. Each card shows up to 3 items and then "N more". Filter chips (All / Unread / one per beep) sit under the title. When a beep chip is selected, the card frame is removed and all of that beep's deliveries are listed.
- **Organising**: long-press or `⋯ → Select` enters multi-select, with "Mark as read / Delete" at the bottom. Swipe left deletes one item. Delete only hides the delivery from this device's inbox. There is no confirmation; an "Undo" toast is shown instead.
- **Detail** is a glass sheet with "Open link", "Copy body" and "Delete". Tapping the beep name switches the home filter to that beep.
- **Me** (sheet): account, four delivery-health checks with fix entries, this device, send test notification, log out. Logging out calls `DELETE /ios/connection`.
- **Settings** (sheet): appearance, language, system notification settings, server.
- **Delivery problems** show a dot on the avatar and a bar at the top of the home screen. A 401 or disabled channel returns the app to the login page with a reason.
- **Visuals** follow `DESIGN.md`. Liquid Glass is used only on system layers: top buttons, search, menus, sheets, alerts, lock screen.

## Compared with Bark

Source: <https://github.com/Finb/Bark>

| Topic           | Bark                                                          | This prototype                                           |
| --------------- | ------------------------------------------------------------- | -------------------------------------------------------- |
| Delivery levels | `level`: active / timeSensitive / passive / critical          | Show `timeSensitive` on the lock screen and detail sheet |
| Critical alerts | Bypass silent and Do Not Disturb (needs an Apple entitlement) | Not in scope. Apply for the entitlement before adding it |
| Grouping        | `group` parameter, grouped in the app and on the lock screen  | Group by beep. Use the beep id as `thread-id`            |
| Tap action      | `url` opens on tap                                            | `url` opens on tap. The detail sheet has "Open"          |
| Icon / sound    | `icon`, `sound`, `call`                                       | Not included                                             |
| Delivery health | None in the app                                               | "Me" shows four checks with a fix entry for each         |

## Needs backend

The prototype marks these with a "需后端" tag. The current `/api/v1/ios` endpoints return only `title`, `body`, `url`, `status`, `event`, `beep_id`, and the times.

| Item                                         | Where it appears             |
| -------------------------------------------- | ---------------------------- |
| Beep name in each delivery                   | Home cards, chips, detail    |
| Read / unread state, mark as read            | Home, multi-select, ⋯ menu   |
| Delete a delivery from this device's inbox   | Swipe, multi-select, detail  |
| Delivery level (time-sensitive)              | Detail, lock screen          |
| `thread-id` in the APNs payload              | Lock screen grouping         |
| Search and paging on inbox                   | Search                       |
| Test-notification endpoint                   | Me                           |
| Universal Link return from the approval page | Login                        |
