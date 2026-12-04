# Features

Choird is an app for managing choir songs with lyrics and chords, and for announcements between the choir. Songs, categories, and set lists are created in a web admin panel. The mobile app downloads that catalog and lets singers read it offline. Posts, comments, likes, and notifications stay on the server and need a connection.

The mobile app does not create or edit songs, categories, or set lists. Those changes happen in the admin panel, then reach phones the next time someone syncs. Admins and managers write posts in the app. Any signed-in user can like a post and comment on it.

## Songs

A song is the chart a singer reads during rehearsal or a service.

Each song stores:

| Field | Purpose |
| --- | --- |
| Title | Name shown in lists and on the song screen |
| Artist | Optional |
| Key | Optional chart key, such as `G` |
| Capo | Optional fret, `0`–`11`. Shown only when greater than `0` |
| Keyboard transpose | Optional semitone shift from the chart key, `-11` to `+11`. `+2` means up a whole step. Shown only when it is not `0` |
| Categories | Optional labels. A song can belong to several |
| Voice links | Optional web addresses for soprano, alto, tenor, and bass recordings |
| Content | Lyrics and chords in ChordPro |

### Admin

Leaders create, edit, search, and delete songs at `/admin`. The content field expects ChordPro, for example:

```text
[G]Amazing grace how [C]sweet the sound
```

The song form also assigns categories and optional voice links. Each voice link is an `http` or `https` address of at most 2048 characters. A blank link is stored as empty. The soprano field notes that a YouTube recording is a typical use.

Songs can be deleted one at a time or in bulk. A song that is still on a set list cannot be deleted, because set songs reference it. The song list shows each song's categories as badges.

### Mobile

The Songs tab lists the local catalog, sorted by title. Each row shows the title, the artist when present, and the key as a chip.

- Search filters the local list by title or artist. A category dropdown beside it lists All Categories and every category on the downloaded songs, sorted by name. Search and the category filter apply together. Neither calls the server. If a sync removes the selected category, the filter returns to all categories.
- Pull to refresh, or the sync button, downloads the full catalog and replaces the local copy.
- The screen shows the last successful sync time.
- Before the first sync, the empty state asks the user to connect once so songs can be used offline.
- If a sync fails and songs are already stored, the existing list stays and an error is shown. If nothing is stored yet, the error replaces the empty state.

Opening a song shows the artist, category chips when the song has any, performance badges (key, capo, keyboard transpose), and the parsed ChordPro chart.

While reading a song, the singer can:

- Show or hide chords. Chords start visible. This choice lasts only for the current visit.
- Change text size across Small (14), Medium (16), Large (18), and Extra Large (20). The choice is saved on the device.
- Hide or show the bottom toolbar so the chart can use the full screen.
- Open Music Links from the overflow menu. The dialog is titled Video Links and lists Soprano, Alto, Tenor, and Bass. A part with a link opens in an external app. A part without a link is shown and cannot be opened. If the link cannot be opened, the screen says it could not open the link.

## Categories

A category is a label leaders use to group songs.

Each category stores a unique name of at most 255 characters.

### Admin

Leaders create, edit, search, and delete categories at `/admin`. The list shows the name, how many songs use it, and when it was last updated, sorted by name. A category that still has songs cannot be deleted, one at a time or in bulk. Songs are assigned from the song form, which offers a searchable list of existing categories.

### Mobile

Categories travel with the song catalog. The Songs tab filters by them, and the song screen shows them as chips. The app does not create or rename categories.

## Set lists

A set list is an ordered group of songs scheduled for a specific date and time, such as a Sunday service.

Each set stores:

| Field | Purpose |
| --- | --- |
| Name | Optional. The app shows "Untitled set" when it is blank |
| Scheduled for | Required date and time. Only one set may use a given time |
| Notes | Optional text shown at the top of the set |
| Songs | At least one song, in a chosen order |
| Created by | The admin user who created the set |

### Admin

Leaders create, edit, search, and delete set lists at `/admin`. The form includes a reorderable list of songs. The creator is recorded automatically from the signed-in admin. The list defaults to the soonest-upcoming schedule last (newest scheduled time first) and shows the song count and creator.

### Mobile

The Set Lists tab lists locally stored sets, newest schedule first. Each row shows the name, the scheduled date and time, and the song count. That time is the clock time entered in the admin panel, shown as entered. A 6:30 AM service still reads 6:30 AM on a phone set to another timezone, and an evening service stays on the scheduled date.

Sync works the same way as songs: pull to refresh or the sync button, a last-synced timestamp, and the same empty and error behavior. Syncing set lists also downloads the full chart for every song on those sets, so a song can be opened from a set without a separate song-catalog sync.

Opening a set shows the schedule, notes, and songs in position order. Each song row shows its position, title, artist, and key. Tapping a song opens the chart. Previous and next buttons move through the set without returning to the list.

## Chord charts

Song content is stored as ChordPro and rendered on the phone.

- Chords in square brackets, such as `[G]`, sit above the lyric they belong to.
- Section markers such as verse, chorus, bridge, intro, outro, pre-chorus, tag, and solo are shown as headings. Short aliases (`soc`, `eoc`, and similar) are recognized.
- Metadata lines such as `{title: ...}` and `{key: ...}` are not drawn as lyrics. Title, artist, key, and capo already have their own fields.
- Empty lines are preserved so the chart keeps its spacing.

## Posts

A post is a text announcement from a leader.

Each post stores:

| Field | Purpose |
| --- | --- |
| Body | Required text, at most 5000 characters. Leading and trailing space is removed |
| Author | The admin or manager who wrote it, shown as their full name |
| Likes | One like per person, with a count and whether the signed-in user liked it |
| Comments | Newest first. Each comment is required text of at most 1000 characters |
| Created | Shown as a short relative time, such as `now`, `5mins`, `10hrs`, `yesterday`, or `6d` |

Posts are not in the admin panel.

### Mobile

The Posts screen is in the menu. It loads the newest 20 posts from the server. Pull to refresh reloads that list. Nothing is saved for offline use. An empty feed says "No posts yet." If the first load fails, the error replaces the list and offers Try again. If a later refresh fails while posts are already showing, those posts stay and a message appears.

Admins and managers see a composer with the hint "Write a post" and a Post button. A blank post is not sent.

Each card shows the author, the relative time, an Edited label when the body has been changed, the text, a like control with the count, and the comment count. Tapping the card opens the post. Saving the same body again does not mark it edited.

The post screen loads the comments. Anyone signed in can write one. An empty thread says "No comments yet." The author can edit or delete the post while they are still an admin or manager. Deleting asks for confirmation and removes the post, its comments, and its likes. An admin can delete any comment. Any other signed-in user can delete only a comment they wrote. Deleting a comment asks for confirmation.

Liking toggles the signed-in user's like. Likes do not send a notification.

## Notifications

A notification records a new post or a new comment for one user.

- A new post notifies every other user. The author is not notified.
- A new comment notifies the post's author and everyone who has already commented on it, except the person who just wrote the comment.
- A like does not notify anyone.
- The snippet is the post or comment text, with extra space collapsed. Longer text is shortened to 140 characters.
- The list is the newest 50, newest first. Each row shows the actor's name, "posted" or "commented", the relative time, and the snippet. Unread rows use a heavier name and a dot. A row whose post was deleted says "This post is no longer available." and does not open.
- Tapping a row opens that post and marks the notification read. If the post is already gone, the screen says it is no longer available.

The menu button shows the unread count. Above 99 it shows `99+`. The app icon shows the same count when the phone supports a badge. The count refreshes when the app returns to the foreground, when the menu opens, when a notification is marked read, and when a push arrives. An empty list says "No notifications yet."

When push is configured, the phone shows a notification for a new post or comment. The title is the actor's name. A post's message is `Posted:` plus the snippet. A comment's message is the snippet. Tapping it opens the post and marks that notification read. The in-app list works when push is not configured. After sign-in, an iOS or Android phone registers its device token. Signing out removes that token. If the same phone later signs in as someone else, the token follows that account.

## Settings

Settings is in the menu. It shows the signed-in name, email, and role, a Change password button, a Sign out button, and the installed app version and build number. Text size is changed on the song screen, not here. Signing out leaves downloaded songs and set lists on the phone, but they stay hidden until the next sign-in, and it removes the device token used for push. The same menu opens Home (Songs and Set Lists), Posts, and Notifications.

Change password asks for the current password, a new password, and a confirmation. The new password must be at least 8 characters and must match the confirmation. The current password must be the one on the account. The app sends `currentPassword`, `password`, and `passwordConfirmation` to `PUT /api/user`. Success shows "Password changed." A wrong current password or another validation error stays in the dialog. If the server cannot be reached, the dialog says to check the connection. An expired session returns the singer to sign-in. The app does not edit the signed-in name or email.

## Accounts

The API has three roles. An admin can do everything, including creating users and assigning roles. A manager can edit songs, categories, and set lists, can write posts, and can edit their own profile, but cannot manage users. A member can read songs and set lists, can like and comment on posts, and can edit their own name, email, and password.

Each account stores a required first name and an optional last name. The app, posts, and notifications show them together as one name.

Admins and managers sign in to the admin panel at `/admin/login`. Members cannot. Admins manage users from the Users screen in that panel. The user form asks for first name, last name, email, and role. Creating a user there emails them a temporary password. Managers do not see that screen. An admin cannot delete their own account, and cannot delete or demote the last admin. A user who still has songs, set lists, posts, or comments cannot be deleted. API clients sign in with `POST /api/login` and send the bearer token for a week.

The mobile app asks for that same email and password before showing songs or set lists. The token is saved on the phone and sent with each request until it expires or the singer signs out. On the phone, Settings can change the password. It cannot change the name or email.
