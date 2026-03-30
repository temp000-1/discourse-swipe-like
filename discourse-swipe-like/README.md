# discourse-swipe-like

A Discourse plugin that adds a **Tinder-style swipe-to-like card deck** at the top of the homepage.

## Features

- 🃏 Card deck showing latest topics
- 👆 Swipe right to **like**, swipe left to **skip** (touch + mouse)
- ❤️ Button controls for skip / open / like
- 📊 Progress bar + live liked/skipped counters
- 🌙 Dark mode compatible
- ⚙️ Admin settings: enable/disable & topics count

## Installation

1. SSH into your Discourse server
2. Add the plugin to your `app.yml`:

```yaml
hooks:
  after_code:
    - exec:
        cd: $home/plugins
        cmd:
          - git clone https://github.com/your-org/discourse-swipe-like.git
```

3. Rebuild the container:

```bash
cd /var/discourse
./launcher rebuild app
```

## Admin Settings

| Setting | Default | Description |
|---|---|---|
| `swipe_like_enabled` | `true` | Show/hide the widget on the homepage |
| `swipe_like_topics_count` | `10` | How many topics to load in each deck |

Go to **Admin → Settings** and search `swipe_like` to configure.

## How liking works

Swiping right (or clicking ❤️) sends a **POST /post_actions** request with `post_action_type_id: 2` (Discourse's built-in like action) for the topic's first post. Anonymous users can browse the deck but cannot like — they'll see a login prompt.

## File structure

```
discourse-swipe-like/
├── plugin.rb
├── config/
│   └── settings.yml
└── assets/
    ├── stylesheets/
    │   └── swipe-like.scss
    └── javascripts/
        └── discourse/
            ├── components/
            │   └── swipe-like.gjs          ← Main widget component
            └── connectors/
                └── discovery-list-container-top/
                    └── swipe-like-connector.gjs  ← Injects widget on homepage
```
