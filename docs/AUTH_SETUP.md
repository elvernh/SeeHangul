# Sign in with Apple and Google

Both providers are implemented in the app. Neither works until the two setup
steps below are done, because each needs something that cannot live in the
repository: a capability on the target, and a per-project OAuth client id.

Nothing about auth talks to a backend — SeeHangul has none. A provider vouches
for the learner, `AccountModel` records who they are on this device, and the
album stays local.

## 1. Sign in with Apple — a capability, one checkbox

The authorization request fails with `ASAuthorizationError.unknown` until the
target carries the entitlement. The app translates that into "This build is
missing the Sign in with Apple capability" rather than a silent nothing.

In Xcode: select the **SeeHangul** target → **Signing & Capabilities** →
**+ Capability** → **Sign in with Apple**. That writes `SeeHangul.entitlements`
and the matching build setting, and adds the capability to the App ID under
team `QU4D5KRV4A`.

Do this in Xcode rather than by hand — the project file is not edited manually
in this repo.

Notes:

- The simulator can run the flow, signed into an Apple Account in Settings.
- Name and email arrive **only on the first authorization** for this App ID. A
  later sign-in carries neither, which is why `AccountModel.signIn(with:)` keeps
  what it already stored.
- To test the first-run path again: Settings → your Apple Account → Sign in with
  Apple → SeeHangul → Stop Using Apple Account.
- A revoked authorization is caught on the next launch by
  `AccountModel.verifyProviderCredential()`, which signs the learner out.

## 2. Google — an OAuth client id, one plist

Google sign-in runs on `ASWebAuthenticationSession` with PKCE, which is the flow
Google documents for native apps. There is no SDK and no Swift package, and the
callback scheme belongs to the session, so nothing is registered in the
Info.plist either.

1. In the [Google Cloud console](https://console.cloud.google.com/apis/credentials),
   create an **OAuth client ID** of type **iOS** with bundle id
   `com.elvernh.SeeHangul`.
2. Create `SeeHangul/Resources/AuthSecrets.plist` with one key:

   ```xml
   <?xml version="1.0" encoding="UTF-8"?>
   <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
   <plist version="1.0">
   <dict>
     <key>GoogleClientID</key>
     <string>1234567890-abcdef.apps.googleusercontent.com</string>
   </dict>
   </plist>
   ```

3. The file is gitignored. Xcode picks it up through the synchronized group — no
   project edit needed. Other features read the same plist for their own keys —
   see [OBJECT_LABELING.md](OBJECT_LABELING.md) — so add to it rather than
   replacing it.

Until it exists, `AuthConfig.isGoogleConfigured` is false and the button reports
"Google sign-in is not configured in this build yet."

The redirect URI is derived, not configured: the reversed client id plus
`:/oauth2redirect`, which is what an iOS OAuth client expects.

## What runs where

| Piece | File |
| --- | --- |
| Apple authorization request, credential mapping, revocation check | `Services/AppleAuthService.swift` |
| Google browser session and token exchange | `Services/GoogleAuthService.swift` |
| Google URLs, form bodies, id_token claims | `Model/GoogleOAuth.swift` |
| PKCE verifier and challenge | `Model/PKCE.swift` |
| Client id lookup | `Services/AuthConfig.swift` |
| Busy state and error copy for the screen | `State/SignInModel.swift` |

`GoogleOAuth` and `PKCE` hold every decision worth checking, so they are unit
tested without a browser or a network (`GoogleOAuthTests`, `PKCETests`).

## Button artwork

Both capsules are ours (`Components/ProviderCapsuleButton.swift`) so the two
marks sit at the same size with the same 12pt gap. Two things to settle before
release:

- **Apple.** A custom Sign in with Apple button is allowed, but Apple's
  guidelines ask for their logo, one of their approved titles ("Continue with
  Apple" is one), a minimum height of 44pt, and the system font for the label.
  This build uses Figtree Bold to match the rest of the screen — a deliberate
  deviation. Swapping in `SignInWithAppleButton` removes the risk and costs the
  icon spacing.
- **Google.** `Components/GoogleGlyph.swift` draws Google's own artwork, kept
  as a vector asset at `Assets.xcassets/Icons/GoogleG.imageset/google-g.svg`
  with `preserves-vector-representation` on. The mark is a Google trademark and
  appears only on the sign-in button, which is the use their branding
  guidelines cover — do not restyle, recolour or crop it.

## Security notes

- The verifier never leaves the device before the token exchange; only its
  SHA-256 challenge is in the authorization URL, and a test asserts that.
- The `state` parameter is checked on the callback; a mismatch is refused.
- No client secret is sent. A public client has none, and shipping one would be
  a mistake.
- The id_token is read, not re-verified: it arrives over TLS directly from
  Google's token endpoint, which is the hop Google's own documentation says may
  be trusted. If a backend is added later, verification belongs there.
