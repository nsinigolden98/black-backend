# BLACK API contract (current generated implementation)

Base prefix: `/v1`. Protected endpoints require `Authorization: Bearer <access_token>`. JSON UUIDs are strings. All user IDs are derived from the validated JWT/session, not trusted from request bodies.

## Auth

| Method | Path | Body / behaviour |
|---|---|---|
| POST | `/auth/register` | `{email,password,username?,display_name?}`; creates account and queues email OTP |
| POST | `/auth/verify-email` | `{email,code}`; consumes code and returns token pair |
| POST | `/auth/login` | `{email,password}`; verified active account only |
| POST | `/auth/refresh` | `{refresh_token}`; rotates token, detects known replay and revokes session family |
| POST | `/auth/logout` | `{refresh_token}` |
| POST | `/auth/forgot-password` | `{email}`; enumeration-resistant response |
| POST | `/auth/reset-password` | `{email,code,new_password}`; revokes all sessions |
| POST | `/auth/resend-verification` | `{email}` |

## Feature routes currently implemented

- Documents: `POST /documents/extract` (multipart field `file`, PDF up to 15 MB and 100 pages; scanned pages are reported but not OCRed).
- Users: `GET /users/me`, `GET|PUT /users/preferences`, `POST /users/delete-account`, `POST /users/block`, `/users/unblock`, `/users/mute`, `/users/unmute`, `/users/reports`, `GET|POST /users/verification`.
- Profiles: `GET /profiles/me`, `PATCH /profiles/me`, `GET /profiles/{id}`, `GET /profiles/{id}/posts`, `GET /profiles/{id}/replies`.
- Posts: `GET|POST /posts`, `DELETE /posts/{id}`, `POST /posts/{id}/media`, `/mentions`, `/repost` (and DELETE to undo), `/view`, `GET /posts/{id}/views`, `POST /posts/view-counts` with `{post_ids:[...]}`.
- Comments: `GET|POST /comments/{post_id}`, `DELETE /comments/item/{id}`.
- Likes: `POST|DELETE /likes/{post_id}`.
- Bookmarks: `GET /bookmarks`, `POST|DELETE /bookmarks/{post_id}`.
- Follows: `POST|DELETE /follows/{id}`, `GET /follows/{id}/followers`, `GET /follows/{id}/following`, `GET /follows/requests`, `POST /follows/requests/{id}` with `{accept:boolean}`.
- Feed/search: `GET /feed`, `POST /feed/impressions`, `POST /feed/feedback`, `GET /search?q=...&kind=all|users|posts`, `GET /search/trending`, `GET /search/suggested-users`, `GET /search/suggested-communities`.
- Communities: `GET|POST /communities`, `GET /communities/stats?ids=id1,id2`, `POST /communities/{id}/join`, `GET /communities/{id}/members`, `GET|POST /communities/{id}/posts`, `GET|POST /communities/{id}/messages`.
- Messaging: `GET|POST /messages/conversations`, `GET|POST /messages/conversations/{id}/messages`, `POST /messages/conversations/{id}/read`, `PATCH|DELETE /messages/conversations/{conversation}/messages/{message}`; direct and group conversation creation supported. WebSocket: `/realtime/ws`; native clients may use an Authorization Bearer header, while browser clients offer subprotocols `black.v1` and `black-bearer.<short-lived-access-token>`. The server closes sockets when the access token expires or the session is revoked.
- Notifications: `GET /notifications`, `POST /notifications/read-all`, `POST /notifications/{id}/read`, `PUT /notifications/preferences`, `POST|DELETE /notifications/devices`.
- Storybook: `GET|POST /storybook/books`, `POST /storybook/books/{book}/series`, `POST /storybook/books/{book}/series/{series}/chapters`, `GET /storybook/books/{book}/chapters`, `POST /storybook/books/{book}/publish`, `POST /storybook/progress`, `POST /storybook/books/{book}/view`, `GET /storybook/books/{book}/analytics`, `GET|POST /storybook/stories`, `POST /storybook/stories/{story}/view`, `GET /storybook/stories/{story}/analytics`, `GET /storybook/saved`, `POST|DELETE /storybook/books/{book}/save`.
- Status stories: `GET|POST /status-stories`, `POST /status-stories/{id}/view`, `DELETE /status-stories/{id}`.
- Opportunities: `GET|POST /opportunities`, `POST /opportunities/{id}/apply`.
- Media: `GET /media`, `POST /media/upload-intents`, `POST /media/complete`, `GET /media/{id}/access`, `POST /media/access-batch`, `DELETE /media/{id}`.
- Download/reviews: `GET /download/release?platform=android`, `GET|POST /download/reviews`, `GET /download/stats`, `POST /download/releases/{id}/download`.
- Admin: `GET /admin/status`, `GET /admin/users?q=...`, `PATCH /admin/users/{id}/status`, `POST /admin/content/{id}/moderate`, `GET /admin/verifications`, `PATCH /admin/verifications/{id}`, `POST /admin/bootstrap-owner` (requires matching verified `BOOTSTRAP_OWNER_EMAIL` or optional bootstrap secret), `GET /admin/stats`, `GET /admin/reports`, `PATCH /admin/reports/{id}`, `GET /admin/audit`, `GET /admin/reviews`, `PATCH /admin/reviews/{id}`, `POST /admin/releases`, `POST /admin/announcement`, `GET|POST|DELETE /admin/roles`.
- Public: `GET /public/announcement`.

## Compatibility and known gaps

This is not yet a drop-in replacement for every frontend call. The source archive includes 28 RPC names. Their SQL definitions are not all included in the supplied archive. Exact historical behaviour for the missing admin role/release/review moderation, announcement, community stats, download stats, post view aggregation, opportunity response and related RPCs must be verified against the live database (read-only) and implemented before switching the frontend. Some feature details still require contract-by-contract verification, including all moderation target types, private media edge cases, community invitation/role workflows, complete opportunity response management and all historical RPC return shapes. The current message WebSocket delivers database notification events; it is not end-to-end encrypted messaging. The feed has initial SQL eligibility/ranking but still needs complete diversity, topic feedback learning, stable cursor and performance validation.

The frontend archive's direct table inventory and RPC inventory are recorded in `FRONTEND_SOURCE_INVENTORY.md`. The route list above reports what this generated API currently exposes; do not treat a planned RPC mapping as implemented code.
