# frozen_string_literal: true

# name: discourse-swipe-like
# about: Adds a Tinder-style swipe-to-like card deck on the Discourse homepage
# version: 1.0.0
# authors: your-name
# url: https://github.com/your-org/discourse-swipe-like

enabled_site_setting :swipe_like_enabled

register_asset "stylesheets/swipe-like.scss"
