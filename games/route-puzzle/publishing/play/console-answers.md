# Route Forge — Google Play Console answers

Prepared for Route Forge `0.1.1+2` / `com.polarthread.routeforge` on
2026-09-02. These answers are bound to the current release contract, shipped
Android manifest, dependency inventory, store listing, and Data Safety
declaration.

The IARC questionnaire can change its exact wording and follow-up prompts. Use
the answer below when the live prompt has the stated meaning. Capture the exact
prompt text, submitted answer, resulting regional ratings, and IARC certificate
before the Console session ends; those observations are required for the
repository's canonical rating evidence.

> Release note: because the declared audience includes children, Google also
> requires the privacy policy to be linked within the app. Candidate `0.1.1+2`
> does not yet expose that link in its UI. Do not complete the first publication
> control until a successor candidate with the in-app link is qualified, unless
> authenticated Play guidance for this exact app explicitly resolves the gap.

## Store setup

| Field | Answer |
| --- | --- |
| App or game | Game |
| Category | Puzzle (`GAME_PUZZLE`) |
| Tag | Puzzle (`puzzle`) |
| Default language | English (United States), `en-US` |
| Support email | `play@afoninsky.xyz` |
| Privacy policy | `https://afoninsky.github.io/game-factory/privacy/` |
| Pricing | Free |

## Ads and app access

| Console prompt | Answer |
| --- | --- |
| Does your app contain ads? | No |
| Is all functionality available without special access? | Yes |
| Restricted access, login, membership, location, or authentication required? | No |
| Access instructions | None; launch the app and all gameplay is immediately available. |

## Target audience and content

Select these target age groups:

- 6–8
- 9–12
- 13–15
- 16–17
- 18 and over

Do **not** select “5 and under.” Children are included in the audience, so use
the child-directed / Families path when Play asks. Route Forge is designed for
a mixed audience age 6 and older, not solely for children.

| Console prompt or meaning | Answer |
| --- | --- |
| Are children included in the target audience? | Yes |
| Is the app designed primarily for children? | No; it is designed for a mixed 6+ audience. |
| Does the app use a neutral age screen? | No; none is needed because there are no ads, accounts, data collection, or restricted SDKs. |
| Does the store listing appeal to children? | Yes / the listing is consistent with the declared mixed 6+ audience. |

## Data Safety

The versioned Data Safety CSV has already been accepted by the Android
Publisher API. If Play displays the section for review, the truthful values are:

| Console prompt or meaning | Answer |
| --- | --- |
| Does the app collect or share any required user data type? | No |
| Is any user data shared with third parties? | No |
| Does the app create accounts? | No |
| Can users request account deletion? | Not applicable; the app has no accounts. |
| Does the app use advertising ID or tracking? | No |

Local puzzle state, settings, tutorial state, solved count, elapsed time, and
best times remain on the device and are not transmitted to Polar Thread.

## IARC content-rating questionnaire

Choose **Game** as the questionnaire category. For prompts with these meanings,
use the following answers:

| Content or feature asked about | Answer | Evidence basis |
| --- | --- | --- |
| Violence, fighting, weapons, injury, blood, or gore | No | Abstract route-building puzzle only. |
| Fear, horror, or disturbing content | No | No horror imagery, threats, or frightening themes. |
| Sexual content, nudity, or sexual themes | No | None present. |
| Profanity, crude humor, or offensive language | No | Interface contains neutral puzzle instructions only. |
| Alcohol, tobacco, drugs, or controlled substances | No | None present. |
| Gambling, simulated gambling, betting, or casino content | No | No gambling mechanics or imagery. |
| Chance-based purchases or loot boxes | No | No purchases or monetization. |
| User-generated content | No | Players cannot create or publish content. |
| Users communicating or interacting with each other | No | No network or social features. |
| Sharing the user's precise location | No | No location permission or location code. |
| Unrestricted web or internet access | No | Gameplay is offline and has no browser or network surface. |
| Digital purchases | No | No billing dependency or purchase flow. |
| Ads | No | No ad SDK or ad content. |

If Play shows a prompt not covered above, do not infer an answer from this
worksheet. Record its exact wording and stop before submission so it can be
answered against repository evidence.

Do not predict the regional rating. Submit the exact answers, then retain the
rating result and IARC certificate shown by Play.

## Other App content declarations

| Declaration | Answer |
| --- | --- |
| News app | No |
| Government app | No |
| Health app or health features | No |
| Financial features | No financial features |
| COVID-19 contact tracing or status app | No |
| User-generated content / social features | No |
| Sensitive permissions | None; only `android.permission.VIBRATE` for optional local haptics |

## First publication boundary

Complete the first app-level Draft → Published transition for the existing
**internal** release only. Do not select Production, change price, broaden the
audience or markets, or add permissions, SDKs, data practices, or capabilities.
