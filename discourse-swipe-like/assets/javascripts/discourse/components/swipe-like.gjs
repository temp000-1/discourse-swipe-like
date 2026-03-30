import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { i18n } from "discourse-i18n";

export default class SwipeLike extends Component {
  @service siteSettings;
  @service currentUser;
  @service router;

  @tracked topics = [];
  @tracked currentIndex = 0;
  @tracked isLoading = true;
  @tracked dragX = 0;
  @tracked isDragging = false;
  @tracked swipeDirection = null; // "like" | "skip" | null
  @tracked likedCount = 0;
  @tracked skippedCount = 0;
  @tracked finished = false;

  startX = 0;
  startY = 0;
  cardEl = null;

  constructor() {
    super(...arguments);
    this.loadTopics();
  }

  async loadTopics() {
    try {
      const result = await ajax("/latest.json", {
        data: {
          per_page: this.siteSettings.swipe_like_topics_count || 10,
        },
      });
      this.topics = result.topic_list?.topics || [];
    } catch (e) {
      popupAjaxError(e);
    } finally {
      this.isLoading = false;
    }
  }

  get currentTopic() {
    return this.topics[this.currentIndex];
  }

  get nextTopic() {
    return this.topics[this.currentIndex + 1];
  }

  get progress() {
    if (!this.topics.length) return 0;
    return Math.round((this.currentIndex / this.topics.length) * 100);
  }

  get cardStyle() {
    if (!this.isDragging) return "";
    const rotate = this.dragX * 0.08;
    return `transform: translateX(${this.dragX}px) rotate(${rotate}deg); transition: none;`;
  }

  get likeOpacity() {
    if (this.dragX <= 0) return 0;
    return Math.min(this.dragX / 80, 1);
  }

  get skipOpacity() {
    if (this.dragX >= 0) return 0;
    return Math.min(Math.abs(this.dragX) / 80, 1);
  }

  // ── Pointer / Touch events ──────────────────────────────────────

  @action
  onPointerDown(event) {
    if (!this.currentUser) return;
    this.isDragging = true;
    this.startX = event.clientX ?? event.touches?.[0]?.clientX ?? 0;
    this.startY = event.clientY ?? event.touches?.[0]?.clientY ?? 0;
    this.cardEl = event.currentTarget;
  }

  @action
  onPointerMove(event) {
    if (!this.isDragging) return;
    const x = event.clientX ?? event.touches?.[0]?.clientX ?? this.startX;
    this.dragX = x - this.startX;
    this.swipeDirection =
      this.dragX > 30 ? "like" : this.dragX < -30 ? "skip" : null;
  }

  @action
  onPointerUp() {
    if (!this.isDragging) return;
    this.isDragging = false;

    if (this.dragX > 80) {
      this.finishSwipe("like");
    } else if (this.dragX < -80) {
      this.finishSwipe("skip");
    } else {
      // snap back
      this.dragX = 0;
      this.swipeDirection = null;
    }
  }

  // ── Button actions ──────────────────────────────────────────────

  @action
  buttonSkip() {
    this.finishSwipe("skip");
  }

  @action
  buttonLike() {
    this.finishSwipe("like");
  }

  // ── Core logic ──────────────────────────────────────────────────

  finishSwipe(direction) {
    const topic = this.currentTopic;
    if (!topic) return;

    if (direction === "like" && this.currentUser) {
      this.sendLike(topic);
      this.likedCount++;
    } else {
      this.skippedCount++;
    }

    this.dragX = 0;
    this.swipeDirection = null;
    this.currentIndex++;

    if (this.currentIndex >= this.topics.length) {
      this.finished = true;
    }
  }

  async sendLike(topic) {
    // Like the first post of the topic (post_number 1)
    try {
      await ajax("/post_actions", {
        type: "POST",
        data: {
          id: topic.id,
          post_action_type_id: 2, // 2 = like in Discourse
          flag_topic: false,
        },
      });
    } catch (e) {
      // Silently ignore (e.g. already liked, rate limited)
      console.warn("Swipe like failed:", e);
    }
  }

  @action
  openTopic() {
    if (!this.currentTopic) return;
    this.router.transitionTo("topic", this.currentTopic.slug, this.currentTopic.id);
  }

  @action
  restart() {
    this.currentIndex = 0;
    this.finished = false;
    this.likedCount = 0;
    this.skippedCount = 0;
    this.loadTopics();
  }

  <template>
    {{#if this.siteSettings.swipe_like_enabled}}
      <div class="swipe-like-wrapper">
        <div class="swipe-like-header">
          <h2 class="swipe-like-title">✨ Discover Topics</h2>
          <div class="swipe-like-stats">
            <span class="stat-like">❤️ {{this.likedCount}}</span>
            <span class="stat-skip">✕ {{this.skippedCount}}</span>
          </div>
        </div>

        {{#if this.isLoading}}
          <div class="swipe-like-loading">
            <div class="swipe-spinner"></div>
            <p>Loading topics…</p>
          </div>

        {{else if this.finished}}
          <div class="swipe-like-finished">
            <div class="finished-emoji">🎉</div>
            <h3>All caught up!</h3>
            <p>You liked <strong>{{this.likedCount}}</strong> and skipped <strong>{{this.skippedCount}}</strong> topics.</p>
            <button class="btn btn-primary" {{on "click" this.restart}}>Start Over</button>
          </div>

        {{else if this.currentTopic}}
          <div class="swipe-like-deck">

            {{! Background / next card }}
            {{#if this.nextTopic}}
              <div class="swipe-card swipe-card--next">
                <div class="card-category-dot"
                  style="background:{{this.nextTopic.category_background_color}}">
                </div>
                <h3 class="card-title">{{this.nextTopic.fancy_title}}</h3>
              </div>
            {{/if}}

            {{! Active / draggable card }}
            <div
              class="swipe-card swipe-card--active
                {{if this.isDragging 'is-dragging'}}
                {{if (eq this.swipeDirection 'like') 'is-liking'}}
                {{if (eq this.swipeDirection 'skip') 'is-skipping'}}"
              style={{this.cardStyle}}
              {{on "mousedown"  this.onPointerDown}}
              {{on "mousemove"  this.onPointerMove}}
              {{on "mouseup"    this.onPointerUp}}
              {{on "mouseleave" this.onPointerUp}}
              {{on "touchstart" this.onPointerDown passive=true}}
              {{on "touchmove"  this.onPointerMove passive=true}}
              {{on "touchend"   this.onPointerUp}}
            >
              {{! Like / Skip badges }}
              <div class="swipe-badge swipe-badge--like"
                style="opacity: {{this.likeOpacity}}">❤️ LIKE</div>
              <div class="swipe-badge swipe-badge--skip"
                style="opacity: {{this.skipOpacity}}">✕ SKIP</div>

              {{! Card content }}
              <div class="card-meta">
                <span class="card-category">{{this.currentTopic.category_id}}</span>
                <span class="card-replies">💬 {{this.currentTopic.reply_count}}</span>
              </div>

              <h3 class="card-title" role="button" {{on "click" this.openTopic}}>
                {{this.currentTopic.fancy_title}}
              </h3>

              {{#if this.currentTopic.excerpt}}
                <p class="card-excerpt">{{this.currentTopic.excerpt}}</p>
              {{/if}}

              <div class="card-footer">
                <span class="card-views">👁 {{this.currentTopic.views}} views</span>
                <span class="card-likes">❤️ {{this.currentTopic.like_count}}</span>
                <span class="card-poster">by {{this.currentTopic.last_poster_username}}</span>
              </div>
            </div>
          </div>

          {{! Progress bar }}
          <div class="swipe-progress-bar">
            <div class="swipe-progress-fill" style="width: {{this.progress}}%"></div>
          </div>
          <p class="swipe-counter">{{this.currentIndex}} / {{this.topics.length}}</p>

          {{! Buttons }}
          <div class="swipe-buttons">
            <button
              class="swipe-btn swipe-btn--skip"
              title="Skip"
              {{on "click" this.buttonSkip}}
            >✕</button>
            <button
              class="swipe-btn swipe-btn--open"
              title="Open topic"
              {{on "click" this.openTopic}}
            >↗</button>
            <button
              class="swipe-btn swipe-btn--like"
              title="Like"
              {{on "click" this.buttonLike}}
            >❤️</button>
          </div>

          {{#unless this.currentUser}}
            <p class="swipe-login-notice">
              <a href="/login">Log in</a> to like topics.
            </p>
          {{/unless}}
        {{/if}}
      </div>
    {{/if}}
  </template>
}
