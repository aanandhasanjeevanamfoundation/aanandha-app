/// Google login. Paste the **Web application** OAuth client ID from Google
/// Cloud Console here. It must be the same value as GOOGLE_CLIENT_ID in
/// as_backend/.env. Leave empty while Google login is not set up.
const googleServerClientId = String.fromEnvironment(
  'GOOGLE_CLIENT_ID',
  defaultValue: '246314210446-noetv27jati2g8cq5ars7ecpsu4bice8.apps.googleusercontent.com',
);

/// Facebook login is set in android/app/src/main/res/values/strings.xml
/// (App ID and Client Token), and FACEBOOK_APP_ID / FACEBOOK_APP_SECRET in
/// as_backend/.env. Set this to true once those are filled.
const facebookConfigured = true;
