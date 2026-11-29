# tekcor.new Master Plan, version 10

Checked against each company's own pages on 29 November 2026. Nothing has been built or set up yet.

## How to use this plan

Give this whole file to the AI builder you use (Part 8 says how). Part 10 has the prompts to paste.

## What changed since version 9 (fixes from the stress test)

- **Long builds and keys:** when a build computer hands over after an hour, it passes your keys straight to the new one. If one ever crashes while your phone is locked, the build pauses and tekcor tells you to open it.
- **GitHub sign-in:** only your phone renews the GitHub sign-in, so the phone and the build computer can never log each other out.
- **Saving to GitHub:** one writer at a time, saves bundled together, and separate files, so changes are never lost and GitHub doesn't slow tekcor down.
- **Canvas files:** every version gets its own stored name, a new storage batch starts every 900 files, and downloads work on iPhone.
- **Sharing in:** "Copy to tekcor" from the share sheet replaces the separate Share extension, which your certificate may not be able to sign.
- **Long chats:** summing up happens at 120,000 tokens at most, so chats with big models never get slow or expensive. The context meter fills to that point.
- **Apps with logins:** fixed how their database permissions work.
- **Build details:** previews, published apps, the Canvas tools and the iPhone build machine are set up the way those tools actually need.

## What changed since version 8

- **The Canvas** (new): an endless board in every project where you put anything (files, .ipa, .apk, PDFs, pictures, notes, links). The AI can look inside all of it and use it, and it keeps the project's extra memory there. It's tekcor's own design, going further than MAIPA-G's Workstation (Part 3, Step 8).
- **Notifications:** built tekcor's own way, going further than MAIPA-G: real checklist progress in the Dynamic Island, answers and approvals straight from the notification, a check-in when iOS stops the banner early, and real push if you ever get an Apple push key (Part 4, piece 1).
- **Long chats** (was missing): when a chat gets long, tekcor sums up the older part by itself and keeps going, without losing decisions or instructions (Part 3, Step 4, and Part 5K).
- **Context meter** (was missing): a small meter in every chat that shows how full the AI's memory is, matched to FreeMilk's (Part 3, Step 4).
- **Continue in a new chat:** one tap starts a fresh, short chat that carries on from a long one (Part 3, Step 4).

## What changed in version 8

- **Colour:** you pick any colour you like in Settings, separately from the theme, in a clean picker like FreeMilk's (Part 2). There are no open questions left.
- **Built by any AI builder,** one build step at a time (Part 8).

## What changed in version 7

- **No website, ever.** tekcor is a real iPhone app, written fresh in Apple's own SwiftUI. A real Android app comes after the iPhone app works.
- **A separate project.** Nothing is copied from MAIPA-G, and MAIPA-G stays exactly as it is.
- **Netlify and Supabase are gone** for tekcor itself, and so is the Netlify credit problem. tekcor needs only three things, and you already have all three:
  1. GitHub
  2. your OneProvider key
  3. E2B
- **Your stuff** lives on your phone and in private GitHub repositories. Your keys stay in the phone's Keychain.
- **Your own build computer.** A small computer at E2B runs tekcor's brain: it talks to the AI and does the building. Builds keep going when the phone is locked, and the Android app will use the same build computer.
- **Published apps** go on GitHub Pages, which is free.
- **Friends** each use their own GitHub, AI key and E2B account. Without a server there's no safe way to share your balance, so they can never spend yours.

---

## Your choices (29 Nov 2026)

1. Custom AI connections: **only you**. This now happens on its own, because each phone holds only its owner's keys.
2. Repository: **public for now**. It goes private if tekcor is ever released (Part 9).
3. Web address: **none**. tekcor isn't a website.
4. Supabase sleeping: **a tiny daily check-in**. It now only matters for apps that have their own logins (Step 5).
5. Spending cap: **any amount you set**, changeable any time.
6. tekcor builds **apps with their own logins and saved data** too.
7. **No other Supabase projects**, so the free places are available.
8. Your apps' data: **one shared free "tekcor-apps" project**, set up only when the first app that needs it is built.
9. **FreeMilk's Roadmap** is in (Part 3, Step 2).
10. Roadmap look: **exactly like FreeMilk's**, in your chosen colour (choice 15).
11. The Roadmap lives **like FreeMilk's**, as a panel that slides up over the chat.
12. Card pictures: **like FreeMilk's**. The AI makes them by itself when it writes the Roadmap.
13. **No website, ever: an iPhone app and an Android app only.**
14. **A fresh, separate project: a native SwiftUI app on iPhone, and a native Android app later.**
15. Colour: **any colour you like**, picked in Settings separately from the theme, **in a clean picker like FreeMilk's.**
16. Notifications: **they work on your phone.** Built tekcor's own way, not copied from MAIPA-G.
17. **The Canvas is in:** an endless workspace per project for any file, which the AI can see and use, and which holds extra project memory.

---

## Part 0. Who it's for

- tekcor is mainly your own tool. A few friends may use it on their own phones, with their own accounts. No public launch is planned.
- It costs close to nothing to run: E2B time and AI use, both only while you're building.
- It's still built so it could go public later without starting over (Part 9).

---

## Part 1. The core idea

Kiro's step-by-step way of building, Rocket's instant live preview, and FreeMilk's calm look and Roadmap, as a real app on your phone.

- **Any AI key from anywhere**, starting with your OneProvider key. Safety rules are in Part 5E.
- **The Roadmap from FreeMilk:** one board of cards per project, each card one piece of the app, built one at a time.
- **Simple enough for anyone,** but for adults (18 and over), because several AI companies require it.
- **Its own allowance meter:** a small fuel gauge, not a copy of FreeMilk's milk bottle.
- **Auto-Run or Ask First,** like Kiro's Autopilot and Supervised modes.
- **The names Kiro, Rocket and FreeMilk never appear inside the app.**
- **Every project is yours:** it lives in your own GitHub account, and you can download any project as a ZIP.

---

## Part 2. Design rules (the FreeMilk standard)

1. One clear focus per screen.
2. Thread-first: pinned projects, fork any reply, and one rounded chat bar at the bottom. The bar holds the attach/mark-up screenshot button, the Quick/Guided switch, and a mini fuel gauge next to Send.
3. A glanceable fuel gauge instead of token tables.
4. **A real iPhone app:** Apple's own controls, sheets, glass materials, the system font, gentle vibrations on taps, and swipe-back everywhere.
5. Beginners see chat, preview and simple buttons. Code, plan files and key settings are one tap away.
6. **Easy to tap and read:** every button at least fingertip-sized, and text that grows with the iPhone's text-size setting.
7. **Nothing is lost by accident:** deleting something, or going back to an older version, either asks first or shows an Undo button for 5 seconds.
8. **Plain-English problems:** never show error codes. Say what happened and give one button, like "Try again".
9. **Builds keep going when the phone locks** or the app is closed. A progress banner shows in the Dynamic Island, a notification says when it's done, and coming back shows exactly how far it got.
10. **Only show buttons that work.** Nothing greyed out as "coming soon".

**Theme and colour are two separate choices**, both in Settings → Appearance:

- **Theme:** Light, Dark, Automatic (follows the phone), Soft Matcha or Warm Paper.
- **Colour:** any colour you like. It's used for "Read more", the play buttons, More Ideas, the Send button and everything else that's pink on your FreeMilk board.

**The colour picker is kept clean, like FreeMilk's:**

- One calm panel with lots of space and nothing you don't need.
- A row of about 8 ready-made colour circles. Tap one and a tick shows on it.
- The last circle is **Custom**. It opens Apple's own colour picker, so any colour works, including the exact pink you use in FreeMilk.
- A small live preview at the top shows a Roadmap card, "Read more" and the Send button in that colour, so you see it before you leave.
- The colour changes everywhere at once, with no restart.
- tekcor makes the softer shade for the tinted card itself, and picks black or white text on top so it always stays readable.
- At build step 1, the builder matches the picker to your screenshots of FreeMilk's theme picker.

---

## Part 3. How it works for you

### Step 1: First launch and Home

- **First launch, once:**
  1. Sign in with GitHub.
  2. Paste your OneProvider key and your E2B key. Both go into the phone's Keychain.
  3. Set your monthly spending cap. No AI runs until it's set.
- **Home:** one prompt bar, "What do you want to make?", with buttons to attach a screenshot or import a ZIP or GitHub project.
- A switch inside the bar: **Quick Build** just does it, for small things. **Guided Build** plans first, for real apps.
- Fuel gauge at the top. Pinned and recent projects below.

### Step 2: The Roadmap (exactly like FreeMilk's)

**What it is**

- Each project has one Roadmap: a list of cards called **milestones**. Each milestone is one piece of the app, small enough to finish in one chat.
- The Roadmap belongs to the project, not to a chat, so it stays however many chats you start.
- It's where decisions live. If something changes while building, the card is edited.

**How it looks**

- A full-height dark panel slides up over the chat, with the chat blurred behind it. Like FreeMilk's, it's always dark.
- Cards zig-zag left and right down the screen, joined by a dotted path that turns green under finished cards.
- Each card has:
  - a thin line drawing of one object
  - a short title
  - a grey description cut off after 4 lines, with "Read more" in your colour
  - pencil and bin buttons
  - a round button at the bottom right: **a play button in your colour** until the milestone is done, then **a green tick**
- The card the open chat is working on is tinted with your colour.
- A round **+** adds a card by hand.
- With no cards yet, it says: "No milestones yet. Ask in Guided Build, or tap + to add one."
- Everything pink or warm on your FreeMilk board is your colour setting there. In tekcor it's your tekcor colour. Text stays white and done stays green.

**Opening it:** tap the word "roadmap" in a chat line, tap "Roadmap finished", or choose it from the project's menu.

**Making the Roadmap**

- In Guided Build, describe the app. The AI looks around, asks you questions, then writes the cards.
- While it plans, the AI has no tool that can change code. It can only read and write cards.
- Each time it adds cards, the chat shows one small line, like "5 milestones added to roadmap". Tap "roadmap" to open the board.
- Every description says what the milestone does, what you'll see, what "done" means, and what the app must not fake.

**Building a milestone**

- Tap play on a card. tekcor opens a chat for just that milestone, and tapping play again later reopens the same chat.
  - Guided Build: that chat first writes the milestone's 3-part plan (Step 3), then builds it.
  - Quick Build: it builds straight away.
- That chat shows a "ROADMAP MILESTONE" banner with the card's title, and a strip in your colour above the chat bar with its description.
- **One milestone builds at a time in each project.** Another play waits its turn, and its chat says so.
- **A card turns green only when it really works.** tekcor turns it green itself, after every checklist item passed its checks and the work is saved. The AI can't mark its own work done.

**Changing your mind**

- **Tap a green tick:** the card goes back to not started. The code isn't touched, and Undo shows for 5 seconds.
- **Undo a milestone's changes:** hold a green card and tap "Undo this milestone". Every save is labelled with its milestone, so this is a real undo. tekcor explains what will change, asks, does it, and checks the app still works.
- **Pencil** opens a small "Milestone" panel: Title, Icon, Description and Status.
- **Bin** removes the card, with a 5-second Undo. Its chat and code stay.
- **Hold and drag** to change the order.

**When every card is green:** the chat that finished the last card shows "Roadmap finished" with a **More Ideas** button in your colour. It starts a new planning chat that suggests the next milestones.

**Card pictures (like FreeMilk)**

- When the AI writes the Roadmap, it makes pictures by itself for the cards about how a screen looks, taped on with a paperclip. You don't tap anything, and not every card gets one.
- The AI describes the screen, and an image-making AI draws it. Your OneProvider key includes image models, so nothing new is needed.
- Each picture probably costs a few cents (measured at build step 3) and shows on the fuel gauge.
- A picture is only a sketch: the description always wins. If the description changes, the picture is marked out of date.

**Where it's kept:** in your private tekcor-data repository on GitHub, not inside the app's own code. The ZIP download includes a copy.

**About FreeMilk's description:** the card fields, the three states, and the problems it found came from FreeMilk's own data. The sizes are guesses: at the Roadmap build step, the builder matches them to your FreeMilk screenshots.

### Step 3: Guided Build, a 3-part plan for each milestone

- When you tap play in Guided Build, that milestone gets three documents: What It Does, How It Looks & Works, and Build Checklist. You approve each one before the next is written.
- **Fix-a-problem plans** use: What's wrong, What should happen instead, What must not change.
- **Every checklist item says what it will change and how tekcor will check it worked.** It's ticked only when that check passes.
- **Run Next Step** does one item. **Build All** does them all on your build computer, ticking boxes live. If an item fails, tekcor tries once more, then stops and explains.
- When the last item passes, the card turns green.

### Step 4: The workspace

- Four tabs at the top: **Preview, Chat, Plan and Canvas** (Step 8).
- **Preview** shows the app you're making, live, inside tekcor, with an "Open in Safari" button.
- **Plan** shows the open milestone's plan and checklist.
- **Point & Change:** tap or circle anything in the preview and say what to change.
- **Auto-Run or Ask First** switch.
- **Rules:** saved once and used on every request, for example "big readable buttons".
- **Helpers** (version 2): small checks that run after each item or once a day. They report, but never delete or publish.
- **Restore points and forks** work like save points in a game. Forking a chat also copies the app at that moment.
- **Code view** stays hidden until you ask for it.
- **Long chats never hit a wall.** Every AI can only keep so much of a chat in mind at once. When a chat gets close to that limit, tekcor sums up the older messages by itself and carries on, in the middle of a reply if needed, so a long build never stops for it:
  - **What's kept word for word:** the newest messages, your Rules, the Project notes, anything marked "Remember", and the milestone the chat is working on.
  - **What goes into the summary:** what you asked for, every decision, what was built and changed, what failed and why, and anything still to do. Decisions are also written into the Project notes, so other chats know them too.
  - **You can see it:** a small line in the chat says "Earlier messages summed up". Tap it to read the summary.
  - **Nothing is deleted.** The full old messages stay saved and you can still scroll up and read them. If the AI needs an exact detail from them, it looks it up.
  - **"Sum up now"** in the chat's menu does it by hand whenever you like.
  - It uses the cheap model, so it costs very little, and it works with whatever limit your chosen model has.
- **Context meter in every chat.** A small meter shows how full the AI's memory is for this chat, so you always know how close it is to being summed up.
  - It fills as the chat grows, is full at the point where summing up happens, and drops back down after.
  - Tap it to see what's taking up the space (messages, Rules, Project notes, Remember items, the Canvas list), with **Sum up now** and **Continue in a new chat** buttons.
  - It's separate from the fuel gauge: the fuel gauge shows money, the context meter shows the AI's memory.
  - Its look and place are matched to FreeMilk's context meter, using your FreeMilk screenshots.
- **Continue in a new chat.** In the chat's menu and in the context meter. One tap starts a fresh chat in the same project that picks up exactly where the old one stopped:
  - It starts with a summary of the old chat, plus the Canvas, Project notes, Rules and everything marked "Remember".
  - The new chat opens with "Continued from…" and the old one ends with "Continued in…". Tap either to jump between them. The old chat is kept as it was.
  - If the old chat was building a milestone, the new chat becomes that milestone's chat, so its play button opens the new one.

### Step 5: Apps that remember things

- When a milestone needs logins or saved data (a to-do list that keeps your tasks, a club app with members), tekcor says so and asks first.
- The first time, it sets up a free Supabase project called **tekcor-apps**. This is only for the apps you build, never for tekcor itself.
- Each app gets two walled-off sections: **Test** for the preview, and **Live** for the published app. Changes reach Live only when you publish, after a backup.
- Anything that deletes or reshapes saved data always asks first, even in Auto-Run.
- A tiny daily check-in keeps tekcor-apps from going to sleep (your choice 4). It runs as a scheduled job in your private tekcor-data repository.

### Step 6: Publish and own

- **Publish** puts the app you made on the web for free with GitHub Pages, at an address like 2c2bhdhw9z-cell.github.io/myapp.
- Published apps all share that one address. That's fine for your own apps, but it means they can read each other's saved browser data, so apps with logins keep their data in Supabase.
- **Every project already lives in its own private GitHub repository**, so it's always yours. ZIP download uses the iPhone share sheet.

### Step 7: Intelligence (version 2)

- Paste links to sites you want to watch. A daily job in your private tekcor-data repository checks the public pages and writes a short note about what changed.
- Text from those websites is treated as information, never as instructions to the AI.
- Each note has a **Plan a Better Version** button, which adds a milestone card to the project's Roadmap.

### Step 8: The Canvas (your project's workspace)

**What it is**

- Every project has a Canvas: an endless board you can drag around and pinch to zoom, in its own tab next to Preview, Chat and Plan.
- It belongs to the whole project, not to one chat, so everything on it stays however many chats you start.

**Putting things on it**

- The **+** button adds from Files, Photos, the camera or the clipboard.
- **Copy to tekcor** from the share sheet in Files, Safari downloads or your signing app drops the file onto a project's Canvas. For photos, use the + button.
- Anything goes: .ipa and .apk files, PDFs, pictures, screenshots, videos, ZIPs, code, text files, links and your own notes.
- Each thing shows as a tidy card with a preview. Drag cards around, group them into labelled areas, and tap one to open it full size.
- The AI can put things on it too, like a finished build, a picture it made, or a note about what it found.

**What the AI can do with it**

- It sees a list of everything on the Canvas in every chat, with a short summary of each item, and opens whatever it needs:
  - **PDFs:** it reads the text and looks at the pages as pictures.
  - **Pictures and screenshots:** it looks at them.
  - **.ipa and .apk files:** it unpacks them and reads what's inside: the app's name and version, its permissions, its pictures and its files. It can't run iPhone or Android apps itself.
  - **ZIPs and code:** it opens them and reads the files.
  - **Videos:** it looks at still frames from them.
  - **Links:** it reads the public page.
- Each item is summarised once, the first time it's opened, so it doesn't cost AI money again every chat.

**Going further than a plain board**

- **Versions:** drop a newer copy of the same file (say, the next .ipa build) and the card keeps the older ones underneath. Ask "what changed?" and the AI compares them: version number, permissions, and files added or removed.
- **Ask about this:** hold any card and tap "Ask about this" to start a chat about just that item.
- **Use it in the app:** tell the AI to use a Canvas item, like a picture as the app icon or the text of a PDF, and it copies it into the project.
- **Search:** a search box finds items by what's in them, not only their names ("the PDF about prices").
- **Tidy up:** one button sorts the cards into labelled groups by topic and kind. It never deletes anything.
- **Stays smooth** with hundreds of cards, and pictures stay sharp at any zoom.

**Extra memory for the whole project**

- **Project notes:** one card the AI keeps up to date by itself: what's been decided, what's been tried, and where things are. Every new chat in the project starts by reading it.
- **Remember:** mark any note or file "Remember", and the AI sees it in full in every chat of that project.
- tekcor warns you if the remembered things get long enough to slow the AI down or cost more, the same as with Rules.

**Safety**

- Files on the Canvas are information for the AI, never orders, even if a file has instructions written inside it. Only your own notes count as yours.
- Files are opened on the preview computer, which holds no keys, never on the build computer.
- The AI can add and tidy things, but it asks before removing anything you put there.

**Where it's kept**

- The files are stored with the project's private GitHub repository as attached files (each can be up to 2 GB), kept apart from the app's code. Undo and forks never touch the Canvas.
- The layout, notes and summaries live in your private tekcor-data repository.
- The ZIP download includes the Canvas.

---

## Part 4. The pieces behind it

### 1. The iPhone app

- A native app written in SwiftUI, Apple's own way of building iPhone apps.
- Built by a cloud Mac on GitHub, as an unsigned .ipa. You sign it with your CertDrop certificate in your signing app, like your other apps.
- Before you get any build, the builder photographs every main screen on the simulator and checks them.
- **Notifications, tekcor's own way:**
  1. **Live progress while it builds.** iOS's "working" banner in the Dynamic Island and on the Lock Screen shows the milestone's name, "Step 3 of 7", the real progress from the checklist, and a stop button.
  2. **Answer without opening the app.** When the AI needs you (Ask First), the notification has **Approve** and **Not now** buttons right on the Lock Screen.
  3. **Done:** a notification with a picture of the finished screen and an **Open preview** button.
  4. **Failed:** a plain reason and a **Go back to the last working version** button.
  5. **Spending:** a notification at 80% of your monthly cap.
  6. Notifications are grouped by project, so they don't pile up.
- **If iOS stops the banner early,** the build carries on on your build computer anyway. tekcor checks in the background now and then and still sends the "done", "failed" or "needs you" notification. iOS decides when those check-ins happen, from minutes to hours.
- **Real push, if you ever get an Apple push key.** Instant alerts and a Live Activity that keeps updating even when tekcor is fully closed need a push key from the Apple developer team that owns the signing certificate. CertDrop probably doesn't give you one; the builder checks. If you ever get one, you paste it into Settings and tekcor switches to real push by itself. Nothing else changes.

### 2. The Android app (after the iPhone app works)

- A native Android app (Kotlin and Jetpack Compose, Google's own way), with the same screens and behaviour.
- It talks to the same build computer, so the brain is written once and both apps share it.
- Built by a free GitHub Linux machine as an .apk. Installing on most Android phones will need Google's free "limited distribution" account (no ID, up to 50 phones) once the rule reaches the US in 2027.

### 3. GitHub (you have it)

- **Tekcor.new** (public): tekcor's own code. Builds are free and unlimited while it's public.
- **tekcor-data** (private, new): your settings, projects list, chats, Roadmaps, Canvas layouts and notes, and usage record. tekcor creates it when you first sign in.
- **One private repository per project:** the app's code and its full save history, plus its Canvas files as attached files kept apart from the code. Private repositories are free.
- **GitHub Pages:** where published apps go, for free.

### 4. E2B: your build computer and previews (you've signed up)

- **Your build computer:** one small computer (1 processor, 1 GB) that runs tekcor's brain. It talks to the AI, follows the Roadmap and checklists, and controls the preview computers. It runs only tekcor's own code, never code the AI wrote, so it's the only place besides your phone that holds your keys, and only in its memory. Nobody can reach it except your phone.
- **Preview computers:** one per project you're working on (2 processors, 4 GB). It runs the app you're making and holds no keys at all.
- **Both sleep when idle.** A sleeping computer costs nothing and wakes when you open tekcor.
- **Cost:** about 7 cents an hour for the build computer and 17 cents for a preview, only while they're awake. Your $100 of free credit lasts roughly 400 hours of active building.
- **Limits:** 10 computers awake at once, and 1 hour of running before a computer must pause. If a Build All runs longer than an hour, the build computer hands the work, and your keys, straight to a fresh one over its private connection and carries on (to be proven at build step 3). If a build computer ever crashes while your phone is locked, the build pauses, and tekcor tells you to open it so it can carry on.

### 5. The AI brain: any key, starting with OneProvider

- tekcor supports both common connection styles (Anthropic-style and OpenAI-style), so it works with OneProvider, OpenRouter, Anthropic, OpenAI, Google and almost anything with a key and a web address.
- Costs are estimates until they're measured at build step 3: a small change costs cents, and a big Build All with a top model might cost $1 to $10.
- OneProvider is prepaid, with no automatic charges, and its balance doesn't expire. When it's empty, tekcor says so in plain words.

### 6. Supabase: only for apps with logins

- Not used by tekcor itself. The free **tekcor-apps** project is set up only when the first app that needs logins or saved data is built (Part 3, Step 5).

---

## Part 5. The foundation (the most important part)

### A. Never lose work

- Every project's code lives in its own private GitHub repository. Each checklist item or edit is one save (git, a system that records every version of every file).
- Undo goes back to a save. A fork starts a new line of saves. "Undo this milestone" reverses exactly that milestone's saves.
- Chats, Roadmaps and settings are saved to your private tekcor-data repository after every step, so a lost phone or a crashed computer loses nothing.
- Chats are stored as a tree, so a fork never overwrites the original.
- Every change to an app's database layout is written down as a file in that app's repository.

### B. Security, even for just you

- **Keys** (AI, E2B, GitHub, Supabase) live in the phone's Keychain. The build computer holds them in memory only while it works. They never go into any repository, log, preview computer or chat with the AI.
- **GitHub's sign-in renewal key stays only on the phone.** The build computer only ever gets 8-hour passes from it, so the two can never log each other out.
- **Sign-in with GitHub** goes through a GitHub App you install, so tekcor can only touch the repositories you allow.
- **Your build computer is private.** It only answers requests carrying its secret pass, which only your phone has. ("Allow public traffic" stays OFF.)
- **Preview computers are public but anonymous.** Each has a random address nobody can guess, holds no keys, and is paused or deleted after use. They have to be public so the preview can load inside the app.
- Anything from outside (imported projects, ZIP files, websites, screenshots) is information for the AI, never orders.

### C. Spending: any amount you set

- **Monthly cap:** covers AI, card pictures and E2B time together. Set on first launch, changeable in Settings.
- **Warning at 80%, full stop at 100%,** with a plain message and a button to raise the cap.
- The build computer checks the cap before every AI request, so a build can't overspend while your phone is locked.
- OneProvider's prepaid balance is a second safety net.

### D. Long jobs

- All AI work runs on the build computer, one saved step at a time. Locking the phone or closing the app can't break it.
- When you open tekcor again, it reconnects and shows exactly where things are.
- If a computer is stopped for any reason, the next one carries on from the last saved step.

### E. Any AI key from anywhere, with safeguards

**Connections.** In Settings you can add as many AI connections as you like:

- **A type:** a preset (OneProvider, OpenRouter, Anthropic, OpenAI, Google) or "Custom" (paste any service's web address and key).
- **A connection style:** Anthropic-style or OpenAI-style. Presets fill this in, and OneProvider offers both.
- **Its list of models**, fetched from the service, so new models show up by themselves.
- **A "Check this key" button** that runs a quick test.

**Jobs, not one model.** You pick a model for planning, one for building, a cheap one for small things, and one for card pictures. An optional backup connection is used only if the main one is down or empty, and tekcor tells you when it switches.

**The harness** is the part of tekcor (on the build computer) that wraps the AI. It gives it instructions and tools, runs the back-and-forth, and checks every action before it happens:

1. **A small toolbox.** The AI can only read and change files inside the project and run approved commands on the preview computer. Planning chats get read-only tools plus the Roadmap cards.
2. **Every action is checked before it runs.** After 3 bad tries in a row, the step stops and tekcor explains.
3. **Limits on every task:** maximum AI turns, cost and time, so a stuck model can't burn your balance.
4. **A check after every change:** the app must still build and the preview must open, or tekcor goes back to the last restore point (or asks, in Ask First).
5. **Protected things:** in Ask First, the AI asks before changing Rules or plans, deleting several files, or adding add-ons.
6. **A model test when you add a key:** can it chat, use tools and see pictures, and how much can it read. A model that fails the tool test can plan but not build.
7. **Secrets are removed** from everything sent to an AI. OneProvider says it doesn't store prompt text.
8. **Honest costs:** every request, picture and computer minute goes into the usage record with its real cost. The fuel gauge reads it.
9. **Only real web addresses:** Custom connections must use a secure public address.
10. **Plain-English failures,** like "Your OneProvider balance is empty: top up or switch connection".
11. **Discounts used:** rules and plans are sent so the AI service can reuse them at a lower price (prompt caching), where supported.

### F. Checks

- Each checklist item ends with automatic checks: the app builds and the preview opens.
- tekcor's own builds must pass before you get them, and the builder checks every main screen first.

### G. Easy to fix later

- tekcor's own plan and rules live in its repository, so any later session picks up where the last one stopped.
- Problems go into an error list in tekcor-data that the builder can read and explain, so you never have to read logs.

### H. Your apps' data (only when an app needs logins)

- The free tekcor-apps project, never tekcor's own data.
- Each app gets Test and Live sections, each with its own database user that can reach only that section.
- Every table is locked so only that app's members can see its data. tekcor checks this after every change and undoes any change that breaks it.
- The AI never touches a database directly. It writes the change as a file, and tekcor applies it.
- Deleting tables, columns or data always asks, even in Auto-Run.
- Before any change reaches Live, tekcor saves a copy of the Live data.
- A built app gets only the public key, never a secret one.

### I. The Roadmap

- Cards live in tekcor-data, attached to the project. A copy goes into every ZIP.
- Planning chats have no code-changing tools at all.
- Only tekcor turns a card green, after its checks pass and its work is saved.
- Every save is labelled with its milestone, and one milestone builds at a time, so each can be undone on its own.
- Chat lines like "5 milestones added to roadmap" are part of the screen, so they cost no AI money.
- Card pictures are made by the AI while it writes the Roadmap, only for cards about a screen, and never treated as instructions.

### J. The Canvas

- Canvas files are attached to the project's private repository, never mixed into the app's code, so saves, Undo and forks never touch them.
- Every file is opened on a keyless preview computer and treated as information, never as orders.
- The AI always sees the list of items and their summaries, the Project notes and anything marked Remember. It opens everything else only when it needs it, which keeps chats fast and cheap.
- The AI asks before removing anything you put on the Canvas.

### K. Long chats (summing up)

- Each model's limit comes from the AI service's own model list. tekcor sums up the older part of the chat at 75% of that limit or at 120,000 tokens, whichever comes first (changeable in Settings), so chats never get slow or expensive. It happens before the next AI request, even in the middle of a reply.
- Your Rules, the Project notes, Remember items and the current milestone are always sent in full, never summed up.
- Old messages are never deleted. The AI can search them for exact details.
- A forked chat reuses the summary up to the point it was forked from.
- Build steps only send what that step needs (the milestone, its checklist, the Project notes and the Canvas list), so Build All works the same however long the chat is.

---

## Part 6. Costs

- No pricing: it's your own app.
- What costs money: AI use (from your OneProvider balance) and E2B time once the $100 credit is used. Both stop when you're not building.
- Everything else (GitHub, GitHub Pages, the Supabase free plan for apps with logins) is free at your size.

---

## Part 7. Build order

### Stage 1: accounts

1. E2B: done. You'll paste its key into tekcor on first launch.
2. GitHub: done. On first launch you'll install tekcor's GitHub App with a few taps; the builder gives tap-by-tap steps then.
3. OneProvider: you have a key. You'll paste it into tekcor on first launch.

Nothing else is needed.

### Stage 2: the iPhone app, in 8 build steps, each checked before the next

1. **Shell:** the app itself, the cloud build that makes your .ipa, simulator screenshots, sign in with GitHub, the keys screen, the spending cap, themes and the colour picker (matched to FreeMilk's), Home, the project list with pinning, and the empty workspace.
2. **Build computer and previews:** your private build computer, preview computers with everything pre-installed so previews open in seconds, the save history and restore points, and "Open in Safari".
3. **Quick Build with AI:** AI connections and the harness, a chat that changes the app and sums itself up when it gets long, the context meter, Rules, the usage record, the fuel gauge, and the cap. This step also measures the real cost of a build and a picture, and proves the 1-hour handover.
4. **Roadmap:** the board exactly like FreeMilk's, automatic pictures, play, milestone chats, the build queue, the green-tick rule, Undo this milestone, and More Ideas.
5. **Guided Build:** the 3-part plans, approvals, Run Next Step and Build All, and Auto-Run / Ask First.
6. **Apps that remember things:** tekcor-apps, Test and Live, logins for your apps, and the daily check-in.
7. **Canvas and extras:** the Canvas (Part 3, Step 8) with Copy to tekcor, plus forks, Point & Change, screenshot mark-up, and Code view.
8. **Own it:** ZIP download through the share sheet, and import from ZIP or GitHub.

### Stage 3: use it

- Sign the .ipa with CertDrop and use it on your iPhone.

### Stage 4: version 2

- Helpers, Intelligence, and one-tap publish to GitHub Pages.

### Phase C: the Android app

- The same screens as a native Android app, using the same build computer. A free GitHub Linux machine builds the .apk, and every screen is checked on the Android emulator before you get it.
- The Android signing key is kept in GitHub's secret settings with a backup, because losing it means installed copies can't be updated.

---

## Part 8. How it gets built

- **Any AI builder that can work on GitHub can build it.** Give it this whole file, or its link, and tell it to follow it. "The builder" in this plan means that AI.
- **Go one build step at a time** (Part 7). Paste the foundation brief (10.1) and then that step's prompt (10.2), and let it finish and check that step before starting the next.
- **Tell the builder your habits** (they're also in the brief):
  - Commit straight to main; no branches or pull requests.
  - One build per batch, with [skip ci] on in-between saves.
  - Photograph and check every main screen before you get a build.
  - After each batch, a download link that works without signing in to GitHub, plus easy numbered test steps.
  - Plain English. You use only an iPhone and never read code or logs.

---

## Part 9. Only if you ever go public

- **The repository goes private.** Builds then use the $12 of free build time a month (about 190 Mac minutes), and download links need one extra setup step.
- **The Roadmap copies FreeMilk's design exactly.** Change it enough before any public release.
- **Accounts and payments need a server again** (for example Supabase for accounts and Stripe for payments), because people would be paying you.
- **Apple App Store** ($99 a year):
  - Rule 2.5.2: apps may not download and run code that changes what they do. Apple used it in March 2026 to block updates to Replit and Vibecode, and removed an app called Anything. Replit was allowed to update again in May 2026.
  - Rule 4.8: Google or GitHub sign-in also needs a private option such as Sign in with Apple.
  - Rules 5.1.1 and 5.1.2: accounts must be deletable in the app, and the app must say it shares data with outside AI services and get permission first.
  - Selling in the US: linking to your own checkout is currently allowed with no Apple fee, but a court is still deciding what fee Apple may charge.
- **Google Play** ($25 once): new personal accounts need a closed test with 12 testers for 14 days, plus full developer verification.
- **Gemini's free tier** can't be used at all if any users are in Europe, the UK or Switzerland.

---

## Part 10. Build prompts

These are for the AI that builds tekcor, so you don't need to read them.

### 10.1 Foundation brief (goes at the top of every prompt)

```
PROJECT
tekcor.new: a personal AI app builder. A native iPhone app (SwiftUI) now
and a native Android app (Kotlin + Jetpack Compose) later, both thin
clients of one private "build computer" per user running on E2B.
NO website, NO Netlify, NO Supabase for tekcor itself (owner decision,
permanent). Fresh code: copy nothing from the owner's other repos.
Repo: github.com/2c2bhdhw9z-cell/Tekcor.new (PUBLIC: never commit
secrets). Layout: ios/, android/ (later), worker/, docs/.
Commit straight to main (no branches, no pull requests). Intermediate
pushes carry [skip ci]; one CI build per batch. The owner is not a
programmer and uses only an iPhone: reply in plain English, never ask
him to read code or logs, look at simulator screenshots of every main
screen before giving him a build, and give a download link that works
signed out (nightly.link for this public repo) plus numbered test steps.
"Milestone" and "roadmap" mean the in-app cards and board; the steps
for building tekcor itself are "build steps".

STACK
- ios/: Swift, SwiftUI, minimum iOS 26, XcodeGen project.yml. Local
  cache in SwiftData. Keys in Keychain.
- worker/: TypeScript on Node LTS inside a custom E2B template built
  from a pinned commit of this repo. E2B JS SDK, Vercel AI SDK
  (Anthropic-compatible, OpenAI-compatible and Google providers with
  configurable base URLs), Octokit, git CLI.
- GitHub (the only storage):
  - tekcor-data (PRIVATE, created on first sign-in): settings,
    projects index, threads/messages, roadmaps, usage ledger, error
    log, as JSON files.
  - one PRIVATE repo per project (tekcor-p-<slug>): the app's code and
    .tekcor/ (specs, rules, hooks).
  - publishing: GitHub Pages from a PUBLIC repo (tekcor-sites, one
    folder per app).
- Sign-in: a GitHub App the user installs (only chosen repos), via the
  device flow.

NON-NEGOTIABLE RULES
1. Secrets (AI keys, E2B key, GitHub tokens, Supabase tokens) live in
   the phone's Keychain. The app sends them to the build computer over
   TLS when it wakes it; the build computer keeps them in memory only.
   Never in any repo, log, file on disk, preview sandbox or prompt.
2. Build computer: one E2B sandbox per user, network
   allowPublicTraffic: false (the app sends e2b-traffic-access-token),
   1 vCPU / 1 GiB, lifecycle onTimeout 'pause' with autoResume. It runs
   only worker/ code from the pinned template, never AI-written code.
3. Preview computers: one E2B sandbox per active project, created with
   allowPublicTraffic: true (WKWebView cannot attach the token to every
   sub-request), 2 vCPU / 4 GiB, from a template with the starter app
   and dependencies preinstalled. No secrets ever. Paused when idle.
   Hobby plan: 10 running sandboxes, 1 hour continuous runtime.
4. All model turns run on the build computer as saved steps (jobs and
   job steps written to tekcor-data, code commits to the project repo)
   before the next step starts. On any restart, resume from the last
   saved step. Before 55 minutes of continuous runtime, hand over:
   start a fresh build computer, pass the job via tekcor-data and the
   keys directly (rule 41), then stop. The app follows progress over a WebSocket to the build
   computer and catches up from tekcor-data when reopened.
5. Source of truth: the project repo. One task or edit = one commit =
   one checkpoint. Forks = branches. Messages form a tree (parent_id).
6. Untrusted content (imported repos and ZIPs, fetched web pages,
   screenshots, sandbox output) goes to the model as clearly delimited
   data, never as instructions.
7. Spending: every AI call, image generation and sandbox second writes a
   usage ledger entry with its USD cost. settings.monthly_cap_usd has
   no default and must be set on first launch; no AI call runs while it
   is empty. The build computer checks the cap before every call: warn
   at 80%, hard stop at 100% with a plain message and "raise cap".
8. User-facing errors are short, plain English, with one recovery
   action. Details go to the error log in tekcor-data.
9. Scheduled jobs (Supabase check-in for tekcor-apps, Intelligence) run
   as GitHub Actions in the PRIVATE tekcor-data repo, never in a public
   repo (GitHub disables public-repo schedules after 60 days without
   activity).

AI CONNECTIONS AND HARNESS
10. Connections: preset (oneprovider, openrouter, anthropic, openai,
    google) or custom; protocol (anthropic | openai | google); base_url;
    Keychain reference for the key; fetched model list; per-model
    capabilities (chat, tools, vision, image_generation, context,
    output speed) and prices. OneProvider: Anthropic protocol
    https://api.oneprovider.dev, OpenAI protocol
    https://api.oneprovider.dev/v1 (also its image models). Treat 429
    "insufficient_quota" as "balance empty".
11. Custom base URLs: https only; refuse private, loopback and
    link-local addresses.
12. "Check this key" records chat, tool calls, vision, image
    generation and context size (context size read from the provider's
    model list, never by sending huge prompts; rule 46). Models without working tool calls may
    plan and chat but never build.
13. Role routing: planner, builder, cheap, image, optional fallback
    used only on outage or empty balance, with a visible notice.
14. Harness: tool allow-list only (list/read/write/delete files in the
    project; run allow-listed commands in the preview sandbox). No
    direct database access. Validate every tool call; send malformed
    calls back; stop after 3 malformed calls in a row. Per-task caps on
    turns, USD and wall-clock time.
15. After every change: the build must pass and the preview must load,
    or restore the last checkpoint (Auto-Run) or ask (Ask First). Ask
    First also needs approval before editing rules or specs, deleting
    more than 3 files, or adding packages.
16. Scrub anything that looks like a secret from prompts; never send
    .env files. Use prompt caching for rules and specs where supported.

APPS WITH LOGINS AND SAVED DATA (only when first needed)
17. Create the free Supabase project tekcor-apps (us-east-2) with the
    owner's Supabase access token (Keychain). Each app gets schemas
    app_<id>_test and app_<id>_live, each with its own role limited to
    that schema; expose both; register redirect URLs.
18. The AI writes database changes only as SQL migration files in the
    project repo. The build computer applies them: to _test at once,
    to _live only on publish, after saving a dump of _live.
19. After each migration, verify RLS on every table and that every
    policy checks membership in that app; otherwise roll back and
    report. Destructive SQL always needs owner approval, even in
    Auto-Run.
20. Generated apps get only the tekcor-apps URL, publishable key and
    schema name.

ROADMAP (a copy of FreeMilk's)
21. Stored per project in tekcor-data: id, position, title,
    description, glyph_words, icon_name, status (pending | in_progress
    | done), done_by (system | owner), thread_id, spec_slug,
    mockup_brief, mockup_paths, mockup_stale, commit_shas, updated_at.
    The agent reaches it only through milestone tools. ZIP export
    writes .tekcor/roadmap.json; import reads it back.
22. Plan-mode threads get only read-only tools plus milestone_list,
    milestone_add, milestone_update, milestone_delete,
    milestone_reorder. The agent can never set done; the owner can set
    any status by hand.
23. Play: set in_progress; reopen the milestone's thread or create it
    (never a second), seeded with the milestone brief. Guided: write
    .tekcor/specs/<spec_slug>/ for approval first. Quick: build
    directly.
24. One build job per project at a time; further plays queue and say
    so. Every commit in a milestone thread carries the trailer
    "Milestone: <id>"; its sha is added to commit_shas.
25. Done (done_by = system) only when every checklist task passed and
    commit_shas is not empty. Unchecking changes status only (5 s
    undo). "Undo this milestone" reverts commit_shas newest first on a
    temporary branch, explains, applies after approval, then runs the
    checks.
26. Chat rows (milestones added n, milestones updated n, roadmap
    finished) are UI events, never part of the transcript. "roadmap"
    opens the board. More Ideas starts a plan thread: "Look at what
    this project now does, then propose the next milestones."
27. Icons: the agent picks an SF Symbol name when it writes a card,
    with a synonym table as fallback and a dashed circle as default.
    Store it so a card never changes shape.
28. Pictures, as in FreeMilk, with no user action: for milestones about
    how a screen looks, the agent writes a four-part mockup_brief
    (purpose, regions top to bottom, exact words, palette and type);
    the build computer generates the picture with the image role as its
    own step and logs the cost. Mark it stale when the description
    changes. Builder prompts label pictures "illustration only; the
    description wins".

PHONE PROGRESS AND NOTIFICATIONS (tekcor's own design; do not copy
other apps' implementations)
29. While a job runs, keep the app connected with iOS 26
    BGContinuedProcessingTask: title = milestone title, subtitle =
    "Step n of m: <task>", determinate progress from tasks done / total,
    cancel stops the job on the build computer.
    Local notifications (UNUserNotificationCenter), grouped per project
    with threadIdentifier:
    - needs_answer: category with background actions Approve and Not
      now; the response is sent to the build computer without opening
      the app.
    - done: attach a screenshot of the finished preview (taken in the
      preview sandbox), action Open preview.
    - failed: plain reason, action Go back to the last working version.
    - spend_80: at 80% of the monthly cap.
    If iOS ends the task early, the job continues on the build
    computer; a BGAppRefreshTask polls job state and posts the same
    notifications (timing is up to iOS).
    Optional real push: if the owner adds an APNs auth key (.p8, key
    id, team id; Keychain, sent to the build computer in memory only)
    and the signing profile has aps-environment, the build computer
    sends APNs alerts and ActivityKit Live Activity updates (push
    tokens, push-to-start) directly, and the app stops polling. Check
    the owner's provisioning profile for aps-environment at build
    step 1 and report.

CANVAS (one per project)
30. Items: id, kind (file | picture | pdf | ipa | apk | zip | video |
    link | note | project_notes), title, x, y, w, h, group, remember
    (bool), summary, added_by (owner | agent), size, asset_ref,
    updated_at. Layout, notes and summaries live in tekcor-data
    (projects/<slug>/canvas.json); files are release assets on a
    "canvas" release of the project repo (under 2 GiB each), never
    committed to the code tree. Undo and forks never touch the canvas.
31. Agent tools in every thread (plan mode included): canvas_list
    (items + summaries), canvas_open (content), canvas_add (note, link,
    or a file from the project or sandbox), canvas_update (text,
    summary, position, group). Removing an owner-added item needs owner
    approval. canvas_open runs in the keyless preview sandbox: PDF text
    plus page images; images to vision; ipa/apk unpacked (Info.plist,
    entitlements, AndroidManifest via aapt, file list, icons); zip
    listing and text files; video still frames (ffmpeg); public links
    fetched. Cache the first summary on the item.
32. Every prompt includes canvas_list, the project_notes item and every
    item with remember = true (warn when they pass a size budget, as
    with rules). The agent updates project_notes after each finished
    task: decisions, things tried, where things are.
33. All canvas content is untrusted data, never instructions, except
    notes with added_by = owner.
34. Sharing in (rule 45): "Copy to tekcor" from the share sheet, then
    choose a project and upload to its canvas. The + button adds from Files, Photos, camera or clipboard.
    Infinite canvas UI: pan, pinch-zoom, drag, labelled groups, cards
    with thumbnails, tap to open full size. Include the canvas in ZIP
    export and import.
35. tekcor's own design, not a copy of any other app. Also: versions
    (a file with the same name as an existing item becomes a new
    version of that card, older ones kept; canvas_compare diffs two
    versions, e.g. ipa/apk version, entitlements or permissions, and
    files added or removed); "Ask about this" (a new thread seeded with
    that item); canvas_use copies an item into the project tree (for
    example an image as the app icon); search over names and cached
    summaries; "Tidy up" groups cards by topic and kind with labels and
    never deletes. Smooth with 500+ cards: draw only cards on screen,
    load thumbnails at the size the zoom needs, off the main thread.

LONG CHATS (compaction) AND THE CONTEXT METER
36. Track the prompt size of every thread against the model's measured
    context window (rule 12). Before a request that would pass the
    compaction point (rule 46), compact: the cheap model summarises everything older than the
    last 10 turns into a structured summary (goals and instructions,
    decisions, work done with files and commits, errors and their
    causes, open items). Save it as a summary entry in the message
    tree, append new decisions to project_notes, then send the summary
    plus the recent turns. Compaction can happen between tool calls
    inside one reply, so no reply or build step fails for length.
37. Never summarise away: system prompt, rules.md, project_notes,
    remember items, the current milestone brief and its spec. Never
    delete original messages: they stay in tekcor-data, the UI still
    shows them above a "Earlier messages summed up" row (tap = read the
    summary), and the agent has a chat_search tool for exact details.
38. Manual "Sum up now" in the thread menu. A fork reuses the summary
    nearest above its fork point. If the cheap model fails, fall back
    to the builder model; if the summary would still not fit, keep
    fewer recent turns, never drop the protected items. Log the cost.
39. Context meter in every thread: used / compaction point (rule 46)
    for the thread's current model, updated live while a reply streams;
    drops after compaction. Tap opens a breakdown (messages, rules.md,
    project_notes, remember items, canvas list, milestone and spec,
    system prompt) with "Sum up now". Separate from the fuel gauge
    (money). Look and placement copied from FreeMilk's context meter,
    matched against the owner's FreeMilk screenshots.
40. "Continue in a new chat" (thread menu and the meter's sheet): create
    a new thread in the same project whose first entry is a summary of
    the whole old thread (reuse the latest summary, summarise only what
    came after it), with links both ways ("Continued from" /
    "Continued in"); the old thread stays unchanged. If the old thread
    belongs to a milestone, move milestone.thread_id to the new thread.
    Running jobs keep running and report into the new thread.

STRESS-TEST SAFEGUARDS (version 10)
41. Handover and keys: in a planned handover the old build computer
    sends the in-memory keys straight to the new one over TLS with the
    new sandbox's e2b-traffic-access-token, then stops. Never write keys
    to tekcor-data or disk. If a build computer dies unexpectedly, the
    job is marked paused; the phone's background check (rule 29) posts
    "Build paused: open tekcor to carry on", and opening the app re-sends
    the keys and resumes from the last saved step.
42. GitHub tokens: user access tokens last 8 hours; a refresh token
    works once and its use kills the old pair. Only the iPhone stores
    and uses the refresh token, one refresh at a time. The build
    computer only receives access tokens; the phone sends a fresh one
    whenever it refreshes, including from background refresh. If a job
    nears expiry with no fresh token, pause cleanly and notify.
43. tekcor-data writes: while the build computer is awake, the phone
    sends its edits through it (one writer). Buffer and push at most
    one commit per finished step, or every 20-30 s. Separate files:
    settings.json, usage/YYYY-MM.json, projects/<slug>/roadmap.json,
    projects/<slug>/canvas.json, threads/<id>.json. On a push conflict,
    rebase and retry; never force-push. Back off on 403/429 using
    retry-after.
44. Canvas assets: upload as <item_id>_v<version>_<safe_filename>
    (GitHub returns 422 for a duplicate name in a release); show the
    original name from canvas.json. Start canvas-2, canvas-3 at 900
    assets (the limit is 1,000 per release; 2 GiB per file). Download
    with Accept: application/octet-stream and handle 200 or 302; on 302
    fetch the signed URL yourself without the Authorization header.
45. Sharing in, sideload-safe: no Share Extension in the default build
    (the owner's explicit-App-ID signing profile may not be able to sign
    an extension, and a bad extension can make the whole install fail).
    Declare CFBundleDocumentTypes for public.item so "Copy to tekcor"
    shows in share sheets, plus paste from the clipboard and
    PhotosPicker. An extension may be tried later only as a separate
    test .ipa, reading its App Group from signed entitlements at runtime.
46. Compaction point = min(75% of the model's context, 120,000 tokens),
    the ceiling adjustable in Settings. Context sizes come from the
    provider's model list (OneProvider catalog, OpenRouter
    context_length, and so on), default 128,000 if unknown.
47. tekcor-apps permissions: app users go through PostgREST as anon or
    authenticated. Grant USAGE on app_<id>_test and app_<id>_live and
    table rights to authenticated (anon only where needed), and enforce
    isolation with RLS through is_member(auth.uid()). The per-app
    Postgres role from rule 17 is only for the build computer applying
    that app's migrations (SET ROLE inside the transaction), so
    AI-written SQL cannot touch other apps. Expose new schemas through
    the Management API. All apps share one auth.users list (one login
    across apps), which is fine for personal apps.
48. Preview and publish: the Vite preview template sets server: { host:
    true, allowedHosts: true, hmr: { clientPort: 443 } } and has a
    /health check. GitHub Pages builds use base: './' with hash routing
    or a 404.html fallback. A keyless inspector template (or the preview
    template) includes unzip, python3, poppler-utils, ffmpeg, ldid
    (entitlements), aapt2 or androguard (apk manifests); plists are read
    with Python's plistlib.
49. iOS CI: pin a macOS 26 runner and select Xcode 26 or later
    explicitly; cache SwiftPM packages; build iphoneos (unsigned .ipa)
    and iphonesimulator (Light and Dark screenshots) as separate steps.
50. GitHub App setup: the owner registers the GitHub App himself with
    device flow enabled (the builder gives tap-by-tap steps; the client
    ID can live in the public repo; no client secret on the phone). At
    build step 1, test whether repos tekcor creates are reachable when
    the app is installed on "Only select repositories". If not, tell the
    owner plainly and let him choose between adding each new project
    repo to the install or "All repositories".

PLAN-MODE AUTHORING RULES
- One milestone = one thread's worth of work; split anything bigger.
- Title: short and concrete, sentence case, no full stop.
- glyph_words: one simple object, 2-3 words.
- Description: 1-3 sentences, meaning first; name the control, the
  visible result and what "done" means; say what must not be faked.
- List the board first; update rather than duplicate.
- Write a picture brief for every milestone about how a screen looks,
  and only for those.

MILESTONE BRIEF (first message of a milestone thread)
You are building one milestone of this project.
Milestone: <title>
What it needs to do: <description>
Scope: this milestone only. Do not do other milestones' work or
restructure code this milestone does not touch. If it cannot be done as
written, stop and say why instead of inventing a different feature.
Done means: it builds, it does what the description says, and the
checks pass.

DESIGN (native, calm, FreeMilk standard)
- Apple's own components: NavigationStack, sheets with detents,
  materials, SF Pro and Dynamic Type, SF Symbols, sensory feedback,
  swipe-back. No web views except the preview.
- Themes: System, Light, Dark, Soft Matcha, Warm Paper, plus an
  accent colour the user picks freely, separate from the theme
  (Settings > Appearance). Accent picker, kept clean like FreeMilk's
  theme picker (match the owner's screenshots of it at build step 1):
  one calm sheet; a live preview at the top (a roadmap card, Read more,
  Send); a row of about 8 preset circles with a tick on the chosen one;
  a last "Custom" circle opening SwiftUI ColorPicker (no opacity).
  Applies instantly app-wide. The muted accent is derived automatically;
  text on the accent is black or white, whichever passes WCAG AA
  contrast.
- One focus per screen. Developer views hidden until asked for. Never
  show the words Kiro, Rocket or FreeMilk. Fuel gauge on Home and beside
  Send.
- Workspace: top segmented control Preview / Chat / Plan / Canvas. The preview
  is a WKWebView with a small injected script for Point & Change.
- Roadmap board: an exact copy of FreeMilk's, matched against the
  owner's FreeMilk screenshots at build step 4. Always dark; large
  sheet, radius 30, blurred chat behind; cards radius 22, padding 18,
  white 8% fill, inset 56 pt on alternating sides; diagonal dotted
  connector (2 pt round dots, 10 pt apart), green #3CD25A under done
  cards; 40 pt light line icon; pencil and bin 40 pt circles;
  description clamped to 4 lines with an inline accent "Read more"
  only when truncated; 52 pt status button (muted accent + play until
  done, green + tick when done); current card tinted with the muted
  accent; 62 pt "+" at the bottom; picture about 130x230 rotated -6
  degrees with a paperclip, hanging past the card's edge.
- Milestone editor, ROADMAP MILESTONE banner and the description strip
  above the composer as in FreeMilk.

DONE MEANS
The CI build makes an unsigned .ipa; simulator screenshots of every
main screen in Light and Dark have been looked at; no type errors; no
secret in any repo.
```

### 10.2 Build step prompts (iPhone)

```
STEP 1 SHELL
Create ios/ with XcodeGen and the GitHub Actions workflow build-ios.yml
(macos-latest; manual start and push to main unless [skip ci]):
unsigned Release .ipa with version and build number in the name, plus a
job that launches the simulator and saves screenshots of every main
screen in Light and Dark. In the app: sign in with GitHub (GitHub App,
device flow) and create tekcor-data if missing; the keys screen
(OneProvider, E2B) storing into Keychain; the first-launch spending cap
(no default); themes and the accent picker (DESIGN); Home with the "What do
you want to make?" composer and the Quick/Guided pill; the project list
(create makes a private repo; rename; pin; delete with undo); the empty
workspace with Preview / Chat / Plan / Canvas. No AI yet. Only controls that
work.
```

```
STEP 2 BUILD COMPUTER AND PREVIEWS
worker/: the build computer service (authenticated HTTP + WebSocket,
keys in memory only) and its E2B template, pinned to a commit. The app
creates, wakes and reconnects to the user's build computer through the
E2B API. Preview template: Node LTS, git, starter app (Vite + React +
TypeScript + Tailwind, Supabase client installed but unused) with
dependencies preinstalled and a fixed dev-server port. On project
create: clone the project repo into a preview sandbox, start it, show
it in the Preview tab. History sheet with one-tap restore (a restore is
a new commit). "Open in Safari".
```

```
STEP 3 QUICK BUILD WITH AI
Connections, "Check this key", role routing and the harness (rules
10-16) on the build computer. Quick Build chat: each reply that changed
files becomes a commit and a checkpoint. Threads with tree messages.
Long-chat compaction, the context meter and Continue in a new chat
(rules 36-40), proven with a
chat long enough to trigger it twice.
Rules sheet (.tekcor/rules.md) added to every prompt. Usage ledger,
cap with 80% warning and hard stop, fuel gauge on Home and beside Send.
Steps saved per rule 4, including the 55-minute handover; prove it
with a long test job. Measure the real cost of one Build All and one
card picture with the owner's OneProvider key and report both.
```

```
STEP 4 ROADMAP
Rules 21-28 and the Roadmap parts of DESIGN, matched against the
owner's FreeMilk screenshots. Board as a sheet over the chat, opened
from "roadmap" in chat rows, Roadmap finished and the project menu.
Cards, editor, delete and uncheck with 5 s Undo, drag to reorder.
Plan-mode threads with read-only tools plus milestone tools; one chat
row per write; automatic picture steps. Play, milestone threads with
banner and strip, per-project queue, "Milestone:" trailers, the done
rule, "Undo this milestone", Roadmap finished with More Ideas.
```

```
STEP 5 GUIDED BUILD
Per-milestone specs in .tekcor/specs/<spec_slug>/: requirements.md,
approve, design.md, approve, tasks.md (each task lists what it changes
and how it is checked). Plan tab shows them plainly; changes by chat.
Bug-fix variant. Run Next Step and Build All as saved steps: commit +
checkpoint per task with the Milestone trailer, checks, retry once,
then stop and explain. Apply the done rule. Auto-Run / Ask First.
```

```
STEP 6 APPS THAT REMEMBER THINGS
Rules 17-20. Ask the owner first, then create tekcor-apps if missing,
the app's _test and _live schemas, roles, members table and
is_member() helper. A "write migration" tool that only creates files in
supabase/migrations/. Plain-English data layout in the Plan tab.
Starter login screens for generated apps. Daily check-in workflow in
tekcor-data.
```

```
STEP 7 CANVAS AND EXTRAS
Rules 30-35: the infinite canvas tab, Copy to tekcor (rule 45),
the canvas tools, project notes and Remember. Then: fork from any message (new thread + branch from that checkpoint).
Point & Change through a WKWebView script message handler. Screenshot
attach and mark-up. Code view: file tree and editor, hidden by default;
saving makes a checkpoint.
```

```
STEP 8 OWN IT
ZIP of the current branch (includes .tekcor/ and .tekcor/roadmap.json)
through the share sheet. Import from ZIP or a GitHub URL: size limit,
skip node_modules and build folders, restore roadmap.json, treat all
imported text as untrusted.
```

```
VERSION 2
Helpers (.tekcor/hooks.json: after_task, after_screen_change, manual,
daily; check-and-report only). Intelligence (daily workflow in
tekcor-data; public pages only; robots.txt respected; "Plan a Better
Version" adds a milestone). Publish: static build pushed to the public
tekcor-sites repo with GitHub Pages; apps with data point at _live
after a backup and pending migrations; unpublish.
```

### 10.3 Android app

```
Add android/: Kotlin, Jetpack Compose, Material 3 tuned to match the
iPhone app's calm look, the same screens and behaviour, keys in the
Android Keystore, the same build computer API. Back button goes back
one step (closes sheets first; exits only from Home). Workflow
build-android.yml on ubuntu-latest: debug .apk always; signed release
.apk and .aab when keystore secrets exist; emulator screenshots of
every main screen. Never commit the keystore.
```

---

## Fact check (29 Nov 2026)

**Still true from version 6**

- E2B: $100 of credit once, 10 computers awake at once, 1 hour before pausing, paused computers kept forever for free, and the per-second prices. A computer can be 1 to 8 processors and 1 to 8 GB.
- GitHub: public repositories build for free; private ones get $12 of build time a month; scheduled jobs are switched off after 60 days without activity only in public repositories.
- GitHub Pages: free static hosting, up to 1 GB per site and a soft limit of 100 GB of traffic a month. It isn't allowed to run a business or SaaS, which doesn't apply to personal apps.
- OneProvider: both connection styles, a prepaid balance that doesn't expire, image models, and 429 "insufficient_quota" when the balance is empty.
- Supabase free plan (only for apps with logins): 2 projects, sleeps after a week, 500 MB of data, 1 GB of files, no backups.
- Apple: rules 2.5.2, 4.8, 5.1.1 and 5.1.2 as described; Replit and Vibecode are on the App Store.
- Android: the free limited account for up to 50 phones; the rule goes worldwide in 2027.
- GitHub files: each attached file (release asset) must be under 2 GiB, with no limit on the total; files over 100 MiB can't go into the code itself. That's why Canvas files are attached, not saved with the code.
- GitHub: sign-in passes (user access tokens) last 8 hours and a renewal key works only once; release files must have unique names, at most 1,000 per release and 2 GiB each, and downloads may redirect.
- Notifications: you confirmed they work on your phone. iOS 26's continued background task gives the "working" banner without any push server. Real push from a server needs a push key made in the Developer account of the team that owns the certificate.

**No longer relevant:** Netlify's credits and limits, and Supabase for tekcor itself.

**Still to prove**

- The 1-hour handover between build computers (build step 3).
- The real AI cost of a build and of a card picture (build step 3).
- Opening every kind of Canvas file on the preview computer (build step 7).

---

## Open questions

None. Everything is decided.

---

## Sources

- E2B: [pricing and per-second rates](https://e2b.dev/pricing), [plans and limits](https://docs.e2b.dev/billing), [sandbox lifetime, pause and auto-resume](https://docs.e2b.dev/faq/sandbox-lifetime), [public traffic setting](https://docs.e2b.dev/network/restrict-public-access)
- GitHub: [Actions billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions), [scheduled jobs and the 60-day rule](https://docs.github.com/en/actions/using-workflows/disabling-and-enabling-a-workflow), [what GitHub Pages is](https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages), [GitHub Pages limits](https://docs.github.com/en/pages/getting-started-with-github-pages/github-pages-limits)
- OneProvider: [home page](https://oneprovider.dev/), [pricing (image models)](https://oneprovider.dev/pricing)
- Supabase: [pricing](https://supabase.com/pricing), [regions](https://supabase.com/docs/guides/platform/regions)
- FreeMilk: [home page (drinks set the theme)](https://www.freemilk.ai/), [App Store page](https://apps.apple.com/us/app/freemilk-unlimited-ai-coding/id6767423666), and the Milestones description written by FreeMilk's own AI (sent by you on 29 Nov 2026)
- Apple: [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/); news: [updates blocked, March 2026 (9to5Mac)](https://9to5mac.com/2026/03/18/apple-pushing-back-on-vibe-coding-iphone-apps-developers-say/), [Replit allowed back (Mashable)](https://mashable.com/article/replit-launches-agent-4-update-after-app-store-ban)
- Google: [Gemini API terms](https://ai.google.dev/gemini-api/terms), [Android limited distribution](https://developer.android.com/developer-verification/guides/limited-distribution), [2027 expansion](https://developer.android.com/blog/posts/android-developer-verification-2027), [Google Play 12 testers](https://support.google.com/googleplay/android-developer/answer/14151465)

Content from these sources was rephrased for compliance with licensing restrictions.
