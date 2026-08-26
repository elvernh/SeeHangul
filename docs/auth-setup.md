# Sign in with Apple and Google — setup

Both flows are written and tested. Neither works until the project carries the
configuration below: Google needs a client id, Apple needs a capability. The
code fails closed without them — the sign-in screen says which one is missing
rather than crashing.

Bundle id: `com.elvernh.SeeHangul`. Team: `QU4D5KRV4A`.

## Google

The app talks to Google directly over `ASWebAuthenticationSession` with PKCE —
no SDK, no `CFBundleURLTypes` entry, no client secret. The callback scheme is
derived from the client id at runtime, so the client id is the only thing to
configure.

1. Open [console.cloud.google.com](https://console.cloud.google.com) and select
   a project, or create one named SeeHangul.
2. **APIs & Services → OAuth consent screen.** Pick **External**, fill in app
   name, support email and developer email, and save. While the screen is in
   *Testing*, add your own Google account under **Test users** — a sign-in from
   an account that is not listed is refused.
3. **APIs & Services → Credentials → Create credentials → OAuth client ID.**
   Application type **iOS**, bundle id `com.elvernh.SeeHangul`. Create.
4. Copy the client id. It ends in `.apps.googleusercontent.com`.
5. Paste it into `SeeHangul/Resources/AuthSecrets.plist`, as the `GoogleClientID`
   string. The file is already there with an empty value, and it is gitignored —
   `docs/AuthSecrets.example.plist` shows the shape.
6. Build and run, then tap **Continue with Google**.

There is nothing to add to the Info.plist. The client type must be **iOS**: the
redirect is the reversed client id, and a Web or Android client produces one the
app cannot register.

## Apple

Sign in with Apple is a signing capability, so it has to be switched on in the
project. The entitlements file is written already —
`SeeHangul/SeeHangul.entitlements`, holding `com.apple.developer.applesignin`.

1. Open `SeeHangul.xcodeproj`, select the **SeeHangul** target, then
   **Signing & Capabilities**.
2. Confirm **Automatically manage signing** is on and the team is set.
3. Click **+ Capability** and add **Sign in with Apple**. Xcode wires
   `CODE_SIGN_ENTITLEMENTS` to the entitlements file and enables the capability
   on the App ID in the developer portal.
   - If Xcode makes a second entitlements file, point the build setting at
     `SeeHangul/SeeHangul.entitlements` and delete the duplicate.
   - This step needs a paid Apple Developer account. A personal team cannot
     enable the capability.
4. The device or simulator has to be signed into an Apple ID —
   **Settings → Sign in to your iPhone**. Without one, Apple returns an error
   the app reports as a missing capability.
5. Build and run, then tap **Continue with Apple**.

Apple returns the learner's name **only on the first authorization**. To see the
first-run behaviour again, revoke the app under
**Settings → Apple Account → Sign in with Apple**.

## What each error means

| The screen says | What to change |
| --- | --- |
| Google sign-in is not configured in this build yet. | `AuthSecrets.plist` is missing, empty, or the key is not `GoogleClientID`. Also raised when the client id is not an iOS client, since no redirect can be derived from it. |
| This build is missing the Sign in with Apple capability. | The capability is not on the target, or the device is not signed into an Apple ID. |
| Google's reply was issued for another app. | The client id in the plist is not the one that started the flow. |
| Google's reply came from somewhere else. | The `iss` claim is not Google. Treat as a failed sign-in, not a config slip. |
| Google's reply did not match this request. | State or nonce mismatch — a stale callback, or a response that is not ours. |
| Google refused the sign-in. Try again. | The token exchange returned non-2xx: consent screen still in Testing without your account listed, or a deleted client. |

## What is checked, and what is not

The id_token is read after the code exchange, which is a direct TLS call to
Google's token endpoint, so its signature is not re-verified — Google documents
this hop as safe. The claims are checked: audience against the client id, issuer
against Google's two spellings, expiry with a minute of leeway, and the nonce
against the one this device sent. `GoogleOAuthTests` covers each refusal.

There is no backend. Both providers are used to identify the learner on this
device; the album never leaves it.
