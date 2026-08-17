# marlin — Age Rating answers

marlin's answer to every item in Apple's Age Rating questionnaire. Each app answers
differently; this is marlin's.

> **These answers are AUTOMATED**, not hand-entered. They live in machine form at
> `fastlane/metadata/rating_config.json` and are pushed to App Store Connect via the API key by
> `fastlane mac metadata` / `submit` (`app_rating_config_path`). This file is the human-readable
> record of the same answers — keep the two in sync. The ASC-portal walkthrough below is a
> fallback for reading/confirming in the UI, not a required manual step.

**Where (portal, if you ever check by hand):** App Store Connect → **General → App Information** →
"Age Ratings" → **Set Up Age Ratings**. (NOT the sidebar "Ratings and Reviews" — that's user reviews.)

**Two answer types per step — don't blanket-answer:**
- **Frequency** items (None / Infrequent / Frequent) → marlin answers **None**.
- **Yes/No** items ("Select if your app has the following:") → marlin answers **No**.

marlin is a plain offline text/Markdown editor — no accounts, no network of its own, no content,
media, chat, purchases, or ads. So every item is **None** or **No**, and the result is **4+**.
Answer per each item's on-screen radio labels; where a label differs from below, the screen wins.

---

## In-App Controls
| Item | Answer |
|---|---|
| Parental Controls | No |
| Age Assurance | No |

## Capabilities
| Item | Answer |
|---|---|
| Unrestricted Web Access | **No** — marlin opens preview links in your default browser via the OS; it does not embed a browser or let you browse the web in-app. |
| User-Generated Content | No |
| Social Media | No |
| Social Media Disabled for Users Under 13 | **No** — answer Yes only if you HAVE social features and are declaring them disabled for under-13s (triggers the Declared Age Range API). marlin has none → No. |
| Messaging and Chat | No |
| Advertising | No |

## Mature Themes
| Item | Answer |
|---|---|
| Profanity or Crude Humor | None |
| Horror/Fear Themes | None |
| Alcohol, Tobacco, or Drug Use or References | None |

## Medical or Wellness
| Item | Type | Answer |
|---|---|---|
| Medical or Treatment Information | frequency | None |
| Health or Wellness Topics | Yes/No | No |

## Sexuality or Nudity
| Item | Answer |
|---|---|
| Mature or Suggestive Themes | None |
| Sexual Content or Nudity | None |
| Graphic Sexual Content and Nudity | None |

## Violence
| Item | Answer |
|---|---|
| Cartoon or Fantasy Violence | None |
| Realistic Violence | None |
| Prolonged Graphic or Sadistic Realistic Violence | None |
| Guns or Other Weapons | None |

## Chance-Based Activities
| Item | Answer |
|---|---|
| Simulated Gambling | None |
| Contests | None |
| Gambling | No |
| Loot Boxes | No |

## Additional Information (final step)
| Field | Answer |
|---|---|
| Calculated Rating | 4+ |
| Age Category / Override | Not Applicable — do NOT select "Made for Kids", do NOT override higher. |
| Age Suitability URL | leave blank |
| | Save. |
