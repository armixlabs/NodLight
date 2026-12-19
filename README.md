<img src="App/Assets.xcassets/NodMark.imageset/Mark.png" width="88" alt="NodLight">

# NodLight

Version 1.0 · Build 11 · [Deutsch](README.de.md)

**Your [Nod](https://github.com/n8n-io/nod) agent on your iPhone.**

NodLight is an independent SwiftUI client by [ARMIX Labs](https://armixlabs.com/). Pick up a conversation from your own Nod server, send a photo or voice message, and follow the agent’s progress while you’re away from your desk.

**iOS 17+ · English and German · Light and dark themes**

| Sign in | Photo chat | Voice message |
| :---: | :---: | :---: |
| [<img src="docs/screenshots/login.webp" width="245" alt="Server sign-in with optional iOS Keychain storage">](docs/screenshots/login.webp) | [<img src="docs/screenshots/thinking.webp" width="245" alt="Photo description and live activity indicator">](docs/screenshots/thinking.webp) | [<img src="docs/screenshots/working-audio.webp" width="245" alt="Nod processing an M4A voice message">](docs/screenshots/working-audio.webp) |

## From a photo to a spoken reply

1. **Ask about a photo.** Tap **+**, choose a photo and ask “What do you see in this picture?” The attachment appears alongside your question. An activity indicator shows when Nod is working.
2. **Follow up by voice.** Tap the microphone to record up to five minutes. Check the timer and keep or discard the recording before sending it. The audio appears in the conversation as an M4A attachment.
3. **Follow the response.** NodLight displays progress updates when Nod provides them. You can see the current step while you wait for the answer.
4. **Listen or share.** Tap an audio reply such as `reply.mp3` to play, pause or restart it. Use the share button to save the file or send it to another app.



Image understanding, transcription and audio replies depend on your Nod setup. You can also tap the logo in the chat header to have your iPhone read text replies aloud.

## Explore the app

- **Chat** — Reopen existing threads and read replies as they stream in.
- **Files and artifacts** — Preview images and documents, search artifacts and open results such as shopping lists and tables.
- **Share extension** — Send a link, text or a file to Nod from another iOS app. The extension has its own sign-in.
- **Tasks** — Check running tasks, stop a task or review pending approvals.
- **Settings** — Follow the system language or select English or German. Choose a dark navy and turquoise theme or a light theme with pink accents.

## Run on your iPhone

1. Open `NodLight.xcodeproj` in Xcode 16 or later.
2. Set the project’s `NODLIGHT_ID` to a unique bundle identifier you control. The share extension derives its identifier by adding `.Share`.
3. Select your signing team for both `NodLight` and `NodLightShare`.
4. Select the `NodLight` scheme, choose your iPhone and press **⌘R**.

To explore without a server, tap **Demo** at the bottom right of the sign-in screen.

## Connect your server

1. Make sure your iPhone can reach your [Nod instance](https://nod.n8n.io/docs/deploy/mac-mini/). For remote access, a private network such as Tailscale lets you keep the server off the public internet.
2. Enter the HTTPS origin, for example `https://nod.example.com`, without a path. NodLight remembers the address across restarts.
3. Enter your Nod authentication token (`NOD_AUTH_TOKEN`) and sign in. You can optionally save the token in the iOS Keychain and load or delete it from the sign-in screen.
4. Enable app lock if you want to require Face ID or your device passcode when returning to the app.

## Privacy and compatibility

Your agent, conversation history and tasks live on your Nod server. Configure [model providers](https://nod.n8n.io/docs/connect/models/) there. NodLight does not require a model provider API key. Depending on your configuration, Nod may send content to external providers.

NodLight uses Nod’s web client endpoints. Server updates may change them. The reference revision is [n8n-io/nod @ 0e04b9c](https://github.com/n8n-io/nod/tree/0e04b9c609823b5c6092ea695623b1bbf8008700). An n8n workflow API endpoint will not work.

When reporting a problem, include your iOS and Nod versions. Remove tokens, private hostnames and personal conversation content from screenshots and logs.

## License and disclaimer

Source code is licensed under [Apache 2.0](LICENSE). The NodLight name, logo, icon and screenshots are excluded from the source code license. No trademark rights are granted.

Provided as is, without warranties to the extent permitted by law. Review agent actions before approving them. See the [disclaimer](DISCLAIMER.md) for limitations and risks.

---

© 2026 [ARMIX Labs](https://armixlabs.com/). NodLight is an independent project and is not affiliated with or endorsed by n8n.
