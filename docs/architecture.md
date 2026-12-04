# Architecture

Choird is a monorepo with two applications that share one catalog:

- `api/` — Laravel API and Filament admin panel. This is the source of truth.
- `mobile/` — Flutter app. It reads the API and keeps a local copy for offline use.

```text
Admin (browser)
    │  session login
    ▼
Filament  /admin
    │
    ▼
Laravel services ──► MySQL or PostgreSQL
    ▲
    │  bearer token JSON
    │
Flutter app
    │
    ▼
Drift (SQLite) on the device
```

Leaders write songs, categories, and set lists in Filament. Admins and managers write posts from the mobile app. The app downloads songs and sets, stores them locally, and renders charts from that cache. Its other writes are the signed-in password, posts, comments, likes, notification read state, and the device token used for push. Posts and notifications stay on the server.

## API

The HTTP API lives under `/api`. Every route except login requires a Sanctum bearer token. Tokens last seven days.

| Resource | Routes | Who |
| --- | --- | --- |
| Login | `POST /api/login` | Public. Returns a bearer token. |
| Session | `POST /api/logout`, `GET/PUT /api/user` | Any signed-in user. Profile updates cannot change `role`. |
| Users | `GET/POST /api/users`, `GET/PUT/DELETE /api/users/{id}` | Admin only |
| Categories | `GET /api/categories`, `GET /api/categories/{id}` | Any signed-in user. Creates and edits happen in the admin panel |
| Songs | `GET/POST /api/songs`, `GET/PUT/DELETE /api/songs/{id}` | Reads: any role. Writes: admin and manager |
| Sets | `GET/POST /api/sets`, `GET/PUT/DELETE /api/sets/{id}` | Reads: any role. Writes: admin and manager |
| Posts | `GET/POST /api/posts`, `GET/PUT/DELETE /api/posts/{id}` | Reads: any role. Create: admin and manager. Update and delete: the author, and only while they are still an admin or manager |
| Comments | `POST /api/posts/{id}/comments`, `DELETE /api/posts/{id}/comments/{id}` | Create: any signed-in user. Delete: the comment's author, or an admin |
| Likes | `POST /api/posts/{id}/like`, `DELETE /api/posts/{id}/like` | Any signed-in user. One like per user |
| Notifications | `GET /api/notifications`, `GET /api/notifications/unread-count`, `POST /api/notifications/{id}/read` | The signed-in user's own rows |
| Device tokens | `POST /api/device-tokens`, `DELETE /api/device-tokens` | The signed-in user. Platform is `ios` or `android` |

List and show responses use Laravel's resource wrapper: a `data` array or object. Field names in JSON are camelCase (`keyboardTranspose`, `scheduledFor`, `setSongs`, `createdAt`). Database columns stay snake_case. Enums in `api/app/Enums/Models/` own both names and the mapping between them.

`GET /api/categories` returns every category, ordered by name. Each item is `id` and `name`. `GET /api/songs` returns every song, ordered by title. A song includes its categories (`id` and `name`) and the four voice links (`sopranoUrl`, `altoUrl`, `tenorUrl`, `bassUrl`). Creating or updating a song accepts `categoryIds` and those voice links. `GET /api/sets` returns every set with its songs and a short song summary (title, artist, key, capo, keyboard transpose), ordered by schedule, newest first. Full ChordPro content, categories, and voice links are not included on the set payload. The app fetches those with `GET /api/songs/{id}`. `scheduledFor` is the wall-clock time entered in the admin. The app displays those hours and minutes as entered.

`GET /api/posts` returns the newest 20 posts. Each item is `id`, `body`, `author` (`id` and `name`), `likeCount`, `likedByMe`, `commentCount`, `createdAt`, and `updatedAt`. The feed does not include comment bodies. `GET /api/posts/{id}` adds `comments`, newest first, each with `id`, `body`, `author`, and `createdAt`. Like routes return `likeCount` and `likedByMe`. `GET /api/notifications` returns the newest 50 for the signed-in user. Each item is `id`, `type` (`post` or `comment`), `actor`, `postId`, `snippet`, `read`, and `createdAt`. Unread count is `{ "data": { "count": 0 } }`. A user resource includes `name` (first and last name together), `firstName`, and `lastName`.

Roles are `admin`, `manager`, and `member`. Admins manage users. Admins and managers edit songs, categories, and set lists, and they can create posts. Members can read the catalog, like and comment on posts, and edit their own name, email, and password. Changing a password requires the current password. An admin cannot delete their own account, and cannot delete or demote the last admin. A user who still has songs, set lists, posts, or comments cannot be deleted. There is no public registration.

The mobile app reads the catalog with GET and changes the signed-in password with `PUT /api/user`. It sends the bearer token on those requests. Create, update, and delete exist for songs and sets so an authorized client can write the catalog. The app does not call those write routes, and it does not write categories. It does call the post, comment, like, notification, and device-token routes.

A health check is available at `/up`.

### Request path

Controllers in `api/app/Http/Controllers/Api/` stay thin. A write goes through:

1. A form request (`SongPostRequest`, `SongPutRequest`, `SetPostRequest`, `SetPutRequest`) that validates input and maps client field names to columns.
2. A single-action service (`CreateSong`, `UpdateSong`, `DeleteSong`, `CreateSet`, `UpdateSet`, `DeleteSet`) whose `handle()` method performs the change.
3. An API resource (`SongResource`, `SetResource`) that shapes the JSON response.

Set create and update run in a database transaction. Updating a set replaces its song rows when `setSongs` is present. Deleting a set cascades to those rows. Deleting a song is blocked while a set still references it. `scheduled_for` is unique, so two sets cannot share a time.

Song, category, set, set-song, post, comment, like, notification, and device-token models extend `BaseModel`. The base constructor sets the table name and fillable columns from the model enum, so those strings are not repeated on the model. `User` stays an `Authenticatable` model so Filament and Sanctum can use it. Its column names still come from `UserModelEnum`. Creating or updating a song syncs its categories inside the same database transaction as the song row. Creating a post or comment writes one notification per recipient in a transaction, then sends push in the same process after the HTTP response returns. The queue worker is a separate process. If `FIREBASE_CREDENTIALS` is unset, the notification rows are still saved and the push is skipped. A token Firebase reports as unregistered is deleted. Registering a token that already exists moves it to the signed-in user.

### Admin panel

Filament serves the admin UI at `/admin`. Login is session-based and uses the `users` table. Only `admin` and `manager` users can open the panel. The Users resource is registered there, and only an admin can open it. User records store `first_name` and `last_name`. Categories are registered for the same admins and managers who edit songs. A category cannot be deleted while songs still use it. Song forms assign categories and the four voice links. Creating a set stamps `created_by_user_id` with the signed-in user. The panel is the supported way to edit the catalog. Posts are written in the mobile app, and the panel has no post screens.

The panel reuses the same models as the API. It does not call the JSON endpoints.

### Deployment

The API is built from `api/Dockerfile` and deployed to Railway. Configuration, migrations, the queue worker, and the admin user command are described in [`api/DEPLOY.md`](../api/DEPLOY.md). Sessions, cache, and queues use the database. Production traffic is trusted from the proxy (`trustProxies` is `*`) so HTTPS and the generated domain work behind Railway.

## Mobile app

The Flutter app (`mobile/`) starts on a sign-in screen. A saved bearer token that has not expired opens Home: the Songs and Set Lists tabs, which stay mounted in an `IndexedStack`. The menu also opens Posts, Notifications, and Settings. Opening a notification switches to Posts and opens that post. Signing out returns to the sign-in screen, removes the device token, and leaves the downloaded catalog on the device. The unread count is kept in memory and on the app icon. It is refreshed after sign-in, when the app resumes, when the menu opens, when a notification is marked read, and when a push arrives.

### Where the API lives

`ApiConfig` chooses the base URL:

- Release builds use `https://choird-production.up.railway.app`.
- Debug builds use `localApiBaseUrl` from `api_config.local.dart` when it is set.
- Otherwise debug builds use `http://10.0.2.2:8000` on Android and `http://127.0.0.1:8000` elsewhere.

`SongApi` and `SetApi` issue GET requests with `Authorization: Bearer` and decode the `data` envelope into `Song` and `SetList`. `AuthApi` sends the password change to `PUT /api/user`. `PostApi` and `NotificationApi` cover the post feed, comments, likes, the notification list, read state, and device tokens. The token is kept in secure storage. A 401 clears it and returns the singer to sign-in. Push uses Firebase Cloud Messaging on iOS and Android. The app registers the FCM token after sign-in and deletes it before sign-out.

### Offline cache

After one successful sync, songs and set lists are usable with no network until the token expires. Posts and notifications are not in this cache. Drift stores five tables in a SQLite database named `choird` under the app support directory (schema version 4):

- `songs` — full song rows, including ChordPro content and the four voice links
- `categories` — id and name for labels attached to downloaded songs
- `song_categories` — which songs use which categories
- `sets` — set metadata
- `set_songs` — order plus the short song summary needed to draw the set list

Screen code talks to repositories, not to the database or HTTP client directly.

`SongRepository`:

- `getLocalSongs()` reads the cache, including each song's categories.
- `syncSongs()` downloads the full catalog, replaces every local song row and its category links, drops categories no remaining song uses, and records the sync time.
- `getSong(id)` returns the cached song, or fetches and upserts that one song when it is missing. Set lists use this so a chart can open offline after a set sync.

`SetRepository.syncSets()` downloads every set, then downloads the full content of each referenced song and upserts those songs, including their categories and voice links. It then replaces the local sets and set-song rows. Song rows that are not part of the sync are left in place, so a set sync does not wipe a previously downloaded catalog. A song sync does the opposite: it replaces the whole song table and rebuilds the category links from that download.

Last-sync timestamps are stored separately from the database, in shared preferences (`SongSyncPreferences`, `SetSyncPreferences`). Text size uses the same store (`SongContentPreferences`).

### Charts

`ChordProParser` turns stored content into lines: empty space, section headings, or lyrics with chord positions. `ChordLyricContent` lays those lines out with chords above the lyric in a monospace face (`Roboto Mono`) so chord alignment stays stable when chords are shown.

## Data model

```text
users
  id, first_name, last_name, email, password, role (admin, manager, member), …

songs
  id, title, artist, key, capo, keyboard_transpose, content,
  soprano_url, alto_url, tenor_url, bass_url,
  created_by_user_id → users, timestamps

categories
  id, name (unique), timestamps

category_song
  id, category_id → categories (restrict on delete), song_id → songs (cascade on delete)
  unique (category_id, song_id)

sets
  id, name, scheduled_for (unique), created_by_user_id → users, notes, timestamps

set_songs
  id, set_id → sets, song_id → songs, position, timestamps
  unique (set_id, position)

posts
  id, body, created_by_user_id → users (restrict on delete), timestamps

post_comments
  id, post_id → posts (cascade on delete), body,
  created_by_user_id → users (restrict on delete), timestamps

post_likes
  id, post_id → posts (cascade on delete), user_id → users (cascade on delete), timestamps
  unique (post_id, user_id)

user_notifications
  id, user_id → users (cascade on delete), actor_user_id → users (null on delete),
  actor_name, post_id → posts (null on delete), type (post, comment),
  snippet, read_at, timestamps

device_tokens
  id, user_id → users (cascade on delete), token (unique), platform (ios, android), timestamps
```

`set_songs.position` starts at 1. The admin repeater writes that order. The set screen sorts by it before display.

## What this design leaves out

These are current boundaries, not planned work:

- Sync is a full download, not a delta. There is no push of local song or set edits, because the app does not edit that catalog.
- Song sync and set sync are independent. Each has its own button and timestamp.
- The mobile app does not edit songs, set lists, or categories. It can change the signed-in password. It does not edit the signed-in name or email.
- Posts, comments, likes, and notifications are online only. The admin panel does not edit them.
- Likes do not create notifications.
