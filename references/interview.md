# Interview guide

For phases 1 and 2 of the kickoff. This isn't a script. Pick the questions that matter for this idea, skip what's already answered (by the owner, by `profile.md`, or by detection), and follow up where an answer is vague. Ask 2–4 questions per turn.

## 1. The goal
- In one sentence: what will you be able to do when this works that you can't do today?
- Picture the first time you use it for real. Where are you, what do you open, what do you see, what do you do?
- What would make it not worth having? (Too slow, missing X, costs money, only works in one place…)
- What do you use or do today instead? What's annoying about it?
- Is part of the point learning something (a language, CI, a platform)? That's a fine reason to build, but name it, because it changes what "worth it" means.

Listen for absolutes: "all", "every", "free", "anywhere", "instantly", "automatically". The reality check has to look hardest at those.

## 2. Users, platforms, environment
- Who uses it: just you, family, friends, the public? How technical? Accounts or not?
- Where does it run: which OS, devices, browsers, and in what order? Anything you own that it must work with (a device, a paid service)?
- Where will you develop and test it? (`profile.md` has the default.) Any part that only works in one place (hardware at another location, a home network)?
- How do users get it and its updates: a URL, an installer, a package manager, an app store, sideloading?

## 3. Data, sources, and constraints
- Where do its data or content come from: an official API, public data, the user's own files, a device, a paid service? Is that use allowed (terms, licensing, rate limits)? What happens when the source changes or disappears?
- Money: one-time (hardware, domains) and monthly (hosting, APIs, subscriptions). What's the ceiling?
- Legal and ethical limits: content rights, scraping, personal data.
- License: the repo is public, and without a LICENSE file nobody may legally reuse the code. Which license (MIT, Apache-2.0, GPL-3.0, …), and do the key dependencies' licenses allow it (e.g. a GPL library inside a distributed app makes the app GPL)? There's no default: explain the main options in a sentence each and recommend one for this project.
- Privacy: what must never end up in the repo, builds, logs, or outbound requests? Everything committed is public from the first push.
- Time: a weekend, a month, ongoing? Fixed dates (a season, an event, a deadline)?

Research while asking. When a question depends on an outside fact (does this API exist, is it free, does it cover X, what does the device allow), look it up and come back with the answer and its status (official / observed / community / unverified), instead of asking the owner to guess. Real samples beat descriptions: fetch one response, count what's in it.

## 4. The reality check (the gate)
Write this up for the owner before any design, in plain language. Keep it short.

**The promise.** One sentence the MVP can actually keep, with its conditions:
"When the MVP is done, you can <do X> on <platform>, <conditions: where, when, with what>."

**The gap.** Hold the promise against the goal in the owner's own words from §1. List what the goal includes that the MVP won't deliver, and why (legal, cost, technical, data not available). Quantify with real data where possible: pull a sample from the actual source and count. If the goal had an absolute, say exactly how far the promise falls short of it ("about 5 of the 14 items each week, not all of them").

**Already possible today.** What can the owner do right now without building anything: an existing app or service, a device they already own, a manual routine? What does building add on top of that? If the honest answer is "not much", say so plainly.

**The riskiest assumption.** The one thing that, if false, sinks the project (video plays smoothly in the chosen UI toolkit, the API returns what's needed, the device accepts commands, users will install it). The cheapest way to test it, ideally before M0 or as M1, and what that costs.

**Cost.** Money and time to the MVP, and ongoing costs.

Then ask: knowing the gap, is it still worth building? Offer three answers, with your recommendation and the reason:
- **Build:** go on to the design.
- **Reshape:** change the goal or the scope, then redo this check.
- **Stop:** not worth it. That's a good outcome of a kickoff, not a failure, because it costs an hour instead of a milestone.

Don't start Phase 3 without an explicit answer. When the answer is build, the promise and the gap go into architecture §1 ("What the MVP won't do") and into a decision, so later sessions hold the project to them.

## 5. Signs to push back on
- More platforms than the first users need.
- A server or an always-on machine where a client-only design would do.
- A dependency on an unofficial source without a fallback or an adapter boundary.
- Paying for hardware or services before the riskiest part is proven.
- A scope that can't fit the time the owner named.
- A goal that only works with something illegal or against a service's terms. Decline that part, and say what the legal version can and can't do.
