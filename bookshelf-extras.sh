#!/usr/bin/env bash
# Book Shelf-এর যে অংশ সাধারণত বদলায় না: আইকন, শুরুর অ্যানিমেশন, রং, থিম, অ্যাপের নাম, অ্যানিমেশন ফাইল।
# build.yml এটি চালায়। রিপোজিটরির মূল ফোল্ডারে রাখুন।
set -e
mkdir -p app/src/main/java/com/boighor/app
cat > app/src/main/java/com/boighor/app/IconView.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.DashPathEffect;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.view.View;

/**
* কোডে আঁকা সরল আইকন (কোনো ছবির ফাইল লাগে না)।
* নতুন আইকন চাইলে: নিচে একটি নাম (const) যোগ করুন, তারপর onDraw-এর switch-এ একটি case লিখুন।
* আঁকার মাপ "r" এককে: ১ মানে পর্দার ছোট দিকের প্রায় ২২%; কেন্দ্র (০,০)।
*/
final class IconView extends View {
// হোম, নেভিগেশন
static final int PLUS = 0, MINUS = 1, BACK = 2, PENCIL = 5;
// পড়ার পাতার টুল
static final int HAND = 10, HIGHLIGHTER = 11, ERASER = 12, SELECT = 13, STAR = 14, UNDO = 15, REDO = 16;
// ডায়ালগ ও বার্তা
static final int TRASH = 17, FOLDER = 18, BOOK = 19, CHECK = 20, INFO = 21, WARN = 22;
// আকার
static final int LINE = 23, ARROW = 24, RECT = 25, OVAL = 26, TRIANGLE = 27, DOWNLOAD = 28;
// লেখা (কিবোর্ড থেকে) ও ⭐ স্টিকার
static final int TEXT = 29, STICKER = 30;
// এডিটের বাতিল (✕) চিহ্ন
static final int CLOSE = 31;
// আপলোড (ওপরমুখী তীর + ট্রে)
static final int UPLOAD = 32;
// ক্লাউড (ওপর-নিচ তীর) ও কাগজের প্লেন (পাঠানো)
static final int CLOUD = 33, SEND = 34, SWAP = 35, DRIVE_OUT = 36, DRIVE_IN = 37, CLOUD_UP = 38, CLOUD_DOWN = 39, GDRIVE = 40, XMARK = 41, CANCELX = 42, HISTORY = 43, TRASHX = 44;

private static final float STROKE_K = 0.82f;   // রেখা একটু সরু (১.০ = আগের মতো)

/** আইকনের রং একটু নরম: উজ্জ্বল রং একটু কমে, গাঢ় রং একটু হালকা হয় (লাল ইত্যাদি রঙিন আইকনও সামান্য নরম)। */
private static int soft(int c) {
int a = (c >>> 24) & 0xFF;
int r = (c >> 16) & 0xFF;
int g = (c >> 8) & 0xFF;
int b = c & 0xFF;
float lum = (0.299f * r + 0.587f * g + 0.114f * b) / 255f;
if (lum > 0.5f) {
r = Math.round(r * 0.82f);
g = Math.round(g * 0.82f);
b = Math.round(b * 0.82f);
} else {
r = Math.round(r + (255 - r) * 0.16f);
g = Math.round(g + (255 - g) * 0.16f);
b = Math.round(b + (255 - b) * 0.16f);
}
return (a << 24) | (r << 16) | (g << 8) | b;
}

private int kind;
private int color;
private final Paint p = new Paint(Paint.ANTI_ALIAS_FLAG);
private final Path path = new Path();
private final RectF rf = new RectF();
private float cx;
private float cy;
private float r;

IconView(Context c, int kind, int color) {
super(c);
this.kind = kind;
this.color = color;
p.setStyle(Paint.Style.STROKE);
p.setStrokeCap(Paint.Cap.ROUND);
p.setStrokeJoin(Paint.Join.ROUND);
}

void setColor(int color) {
this.color = color;
invalidate();
}

void setKind(int kind) {
this.kind = kind;
invalidate();
}

// ------------------------------------------------------------ ছোট সাহায্যকারী

private float px(float a) {
return cx + a * r;
}

private float py(float b) {
return cy + b * r;
}

private void line(Canvas c, float a1, float b1, float a2, float b2) {
c.drawLine(px(a1), py(b1), px(a2), py(b2), p);
}

/** বিন্দুগুলো জুড়ে রেখা আঁকে; close = true হলে শেষে শুরুতে ফেরে। */
private void poly(Canvas c, boolean close, float... v) {
path.reset();
path.moveTo(px(v[0]), py(v[1]));
for (int i = 2; i + 1 < v.length; i += 2) {
path.lineTo(px(v[i]), py(v[i + 1]));
}
if (close) {
path.close();
}
c.drawPath(path, p);
}

private void dot(Canvas c, float a, float b, float rad) {
p.setStyle(Paint.Style.FILL);
c.drawCircle(px(a), py(b), rad * r, p);
p.setStyle(Paint.Style.STROKE);
}

/** তীরের মাথা: (x,y) ডগা, (dx,dy) যেদিকে তীর যাচ্ছে। */
private void head(Canvas c, float x, float y, float dx, float dy) {
float bx = x - dx * 0.6f;
float by = y - dy * 0.6f;
line(c, x, y, bx - dy * 0.5f, by + dx * 0.5f);
line(c, x, y, bx + dy * 0.5f, by - dx * 0.5f);
}

private void starPath(float big) {
path.reset();
for (int i = 0; i < 10; i++) {
double a = -Math.PI / 2 + i * Math.PI / 5;
float rad = (i % 2 == 0) ? big : big * 0.45f;
float x = px((float) Math.cos(a) * rad);
float y = py((float) Math.sin(a) * rad);
if (i == 0) {
path.moveTo(x, y);
} else {
path.lineTo(x, y);
}
}
path.close();
}

private void star(Canvas c, float big) {
starPath(big);
c.drawPath(path, p);
}

/** বর্তমান path-টি হালকা রঙে ভরে, তার ওপর রেখা টানে (দুই-স্তরের প্রিমিয়াম ধাঁচ)। */
private void duo(Canvas c, int fillAlpha) {
int a = p.getAlpha();
p.setStyle(Paint.Style.FILL);
p.setAlpha(fillAlpha);
c.drawPath(path, p);
p.setStyle(Paint.Style.STROKE);
p.setAlpha(a);
c.drawPath(path, p);
}

private void polyDuo(Canvas c, int fillAlpha, float... v) {
path.reset();
path.moveTo(px(v[0]), py(v[1]));
for (int i = 2; i + 1 < v.length; i += 2) {
path.lineTo(px(v[i]), py(v[i + 1]));
}
path.close();
duo(c, fillAlpha);
}

private void roundDuo(Canvas c, float l, float t, float rr, float b, float rad, int fillAlpha) {
rf.set(px(l), py(t), px(rr), py(b));
path.reset();
path.addRoundRect(rf, rad * r, rad * r, Path.Direction.CW);
duo(c, fillAlpha);
}

/** ইউ-টার্ন তীর (পূর্বাবস্থা)। */
private void undoShape(Canvas c) {
c.save();
c.translate(0f, -0.22f * r);
rf.set(px(-0.55f), py(-0.3f), px(1.15f), py(1.4f));   // বাঁকের বৃত্ত: কেন্দ্র (০.৩, ০.৫৫), ব্যাসার্ধ ০.৮৫
path.reset();
path.moveTo(px(-1.2f), py(-0.3f));
path.lineTo(px(0.3f), py(-0.3f));
path.arcTo(rf, -90f, 180f);
path.lineTo(px(-0.5f), py(1.4f));
c.drawPath(path, p);
line(c, -1.2f, -0.3f, -0.55f, -0.95f);
line(c, -1.2f, -0.3f, -0.55f, 0.35f);
c.restore();
}

// ------------------------------------------------------------ আঁকা

@Override
protected void onDraw(Canvas c) {
float w = getWidth();
float h = getHeight();
float s = Math.min(w, h);
cx = w / 2f;
cy = h / 2f;
r = s * 0.22f;
p.setColor(soft(color));
p.setStyle(Paint.Style.STROKE);
p.setPathEffect(null);
p.setStrokeWidth(s * 0.075f * STROKE_K);

switch (kind) {
case PLUS:
line(c, -1f, 0f, 1f, 0f);
line(c, 0f, -1f, 0f, 1f);
break;

case MINUS:
line(c, -1f, 0f, 1f, 0f);
break;

case CLOSE:   // ✕ (ক্রস)
line(c, -0.95f, -0.95f, 0.95f, 0.95f);
line(c, -0.95f, 0.95f, 0.95f, -0.95f);
break;

case BACK:
line(c, 0.5f, -1f, -0.5f, 0f);
line(c, -0.5f, 0f, 0.5f, 1f);
break;

case PENCIL: {   // কলম
c.save();
c.rotate(45f, cx, cy);
roundDuo(c, -0.55f, -1.9f, 0.55f, 0.95f, 0.2f, 40);
line(c, -0.55f, -1.25f, 0.55f, -1.25f);
polyDuo(c, 150, -0.55f, 0.95f, 0f, 1.95f, 0.55f, 0.95f);
c.restore();
break;
}

case HIGHLIGHTER: {   // হাইলাইটার
c.save();
c.rotate(45f, cx, cy);
roundDuo(c, -0.7f, -1.9f, 0.7f, 0.05f, 0.25f, 40);
polyDuo(c, 110, -0.7f, 0.05f, 0.7f, 0.05f, 0.42f, 0.95f, -0.42f, 0.95f);
roundDuo(c, -0.24f, 0.95f, 0.24f, 1.5f, 0.1f, 160);
c.restore();
p.setColor(0xFFFFC83D);
p.setAlpha(230);
p.setStrokeWidth(s * 0.1f * STROKE_K);
line(c, -1.55f, 1.7f, 0.15f, 1.7f);
break;
}

case ERASER: {   // ইরেজার (রাবার)
c.save();
c.rotate(-40f, cx, cy);
rf.set(px(-1.4f), py(-0.8f), px(1.4f), py(0.8f));
path.reset();
path.addRoundRect(rf, r * 0.35f, r * 0.35f, Path.Direction.CW);
c.save();
c.clipRect(px(-0.15f), py(-1.2f), px(1.6f), py(1.2f));
int a0 = p.getAlpha();
p.setStyle(Paint.Style.FILL);
p.setAlpha(130);
c.drawPath(path, p);
p.setStyle(Paint.Style.STROKE);
p.setAlpha(a0);
c.restore();
c.drawPath(path, p);
line(c, -0.15f, -0.8f, -0.15f, 0.8f);
c.restore();
break;
}

case SELECT: {   // বক্স সিলেক্ট (ড্যাশ-দেওয়া বক্স ও কোণার বিন্দু)
p.setStrokeWidth(s * 0.06f * STROKE_K);
p.setPathEffect(new DashPathEffect(new float[]{r * 0.5f, r * 0.4f}, 0f));
rf.set(px(-1.15f), py(-1.15f), px(1.15f), py(1.15f));
c.drawRoundRect(rf, r * 0.15f, r * 0.15f, p);
p.setPathEffect(null);
dot(c, -1.15f, -1.15f, 0.2f);
dot(c, 1.15f, -1.15f, 0.2f);
dot(c, -1.15f, 1.15f, 0.2f);
dot(c, 1.15f, 1.15f, 0.2f);
break;
}

case HAND: {   // হাত / সরানো (চার দিকের তীর, মাঝে বিন্দু)
p.setStrokeWidth(s * 0.065f * STROKE_K);
line(c, -1.35f, 0f, -0.3f, 0f);
line(c, 0.3f, 0f, 1.35f, 0f);
line(c, 0f, -1.35f, 0f, -0.3f);
line(c, 0f, 0.3f, 0f, 1.35f);
head(c, 1.35f, 0f, 1f, 0f);
head(c, -1.35f, 0f, -1f, 0f);
head(c, 0f, -1.35f, 0f, -1f);
head(c, 0f, 1.35f, 0f, 1f);
dot(c, 0f, 0f, 0.22f);
break;
}

case STAR:
star(c, 1.5f);
break;

case UNDO:
undoShape(c);
break;

case REDO:
c.save();
c.scale(-1f, 1f, cx, cy);
undoShape(c);
c.restore();
break;

case TRASH: {
polyDuo(c, 45, -1.0f, -0.4f, -0.8f, 1.4f, 0.8f, 1.4f, 1.0f, -0.4f);
line(c, -1.4f, -0.75f, 1.4f, -0.75f);
poly(c, false, -0.5f, -0.75f, -0.5f, -1.25f, 0.5f, -1.25f, 0.5f, -0.75f);
line(c, -0.35f, 0.05f, -0.35f, 0.9f);
line(c, 0.35f, 0.05f, 0.35f, 0.9f);
break;
}

case FOLDER:
polyDuo(c, 55, -1.4f, -0.95f, -0.35f, -0.95f, 0.1f, -0.45f, 1.4f, -0.45f, 1.4f, 1.1f, -1.4f, 1.1f);
line(c, -1.4f, -0.1f, 1.4f, -0.1f);
break;

case BOOK:
polyDuo(c, 55, 0f, -0.7f, -1.4f, -1.0f, -1.4f, 0.95f, 0f, 1.25f);
polyDuo(c, 55, 0f, -0.7f, 1.4f, -1.0f, 1.4f, 0.95f, 0f, 1.25f);
line(c, -0.85f, -0.15f, -0.4f, -0.05f);
line(c, 0.85f, -0.15f, 0.4f, -0.05f);
break;

case CHECK:
poly(c, false, -1.0f, 0.1f, -0.3f, 0.85f, 1.05f, -0.85f);
break;

case INFO:
dot(c, 0f, -0.95f, 0.18f);
line(c, 0f, -0.35f, 0f, 1.1f);
break;

case WARN:
line(c, 0f, -1.1f, 0f, 0.35f);
dot(c, 0f, 1.0f, 0.18f);
break;

case LINE:
line(c, -1.1f, 1.1f, 1.1f, -1.1f);
break;

case ARROW:
line(c, -1.1f, 1.1f, 1.1f, -1.1f);
head(c, 1.1f, -1.1f, 0.707f, -0.707f);
break;

case RECT:
roundDuo(c, -1.1f, -1.1f, 1.1f, 1.1f, 0.2f, 35);
break;

case OVAL:
rf.set(px(-1.3f), py(-0.95f), px(1.3f), py(0.95f));
path.reset();
path.addOval(rf, Path.Direction.CW);
duo(c, 35);
break;

case TRIANGLE:
poly(c, true, 0f, -1.25f, 1.35f, 1.0f, -1.35f, 1.0f);
break;

case DOWNLOAD:   // নিচমুখী তীর + ট্রে
line(c, 0f, -1.2f, 0f, 0.6f);
poly(c, false, -0.7f, -0.05f, 0f, 0.7f, 0.7f, -0.05f);
line(c, -1.2f, 1.3f, 1.2f, 1.3f);
break;

case UPLOAD:   // ওপরমুখী তীর + ট্রে
line(c, 0f, 1.2f, 0f, -0.6f);
poly(c, false, -0.7f, 0.05f, 0f, -0.7f, 0.7f, 0.05f);
line(c, -1.2f, -1.3f, 1.2f, -1.3f);
break;

case CLOUD: {   // ক্লাউড (নিচ খোলা) + তার ভিতর থেকে নামা-ওঠা দুই তীর
path.reset();
path.moveTo(px(1.0f), py(0.1f));
rf.set(px(0.4f), py(-1.1f), px(1.6f), py(0.1f));
path.arcTo(rf, 90f, -190f);
rf.set(px(-0.9f), py(-1.9f), px(0.9f), py(-0.1f));
path.arcTo(rf, -5.8f, -168.4f);
rf.set(px(-1.6f), py(-1.1f), px(-0.4f), py(0.1f));
path.arcTo(rf, -80f, -190f);
c.drawPath(path, p);
line(c, -0.6f, -0.45f, -0.6f, 1.5f);
head(c, -0.6f, 1.5f, 0f, 1f);
line(c, 0.6f, 1.5f, 0.6f, -0.45f);
head(c, 0.6f, -0.45f, 0f, -1f);
break;
}

case DRIVE_OUT:   // ড্রাইভ থেকে বাইরে (ওপরে) তীর
case DRIVE_IN:    // ড্রাইভের ভিতরে (নিচে) তীর
poly(c, true, -0.35f, -0.2f, 0.35f, -0.2f, 1.25f, 1.0f, 0.9f, 1.45f, -0.9f, 1.45f, -1.25f, 1.0f);
poly(c, true, 0f, 0.35f, 0.45f, 1.0f, -0.45f, 1.0f);
if (kind == DRIVE_OUT) {
line(c, 0f, -0.5f, 0f, -1.4f);
head(c, 0f, -1.4f, 0f, -1f);
} else {
line(c, 0f, -1.45f, 0f, -0.55f);
head(c, 0f, -0.55f, 0f, 1f);
}
break;

case CLOUD_UP:
case CLOUD_DOWN: {
path.reset();
rf.set(px(-1.55f), py(-0.45f), px(-0.15f), py(0.95f));
path.arcTo(rf, 90f, 180f);
rf.set(px(-0.85f), py(-1.2f), px(0.85f), py(0.5f));
path.arcTo(rf, 190f, 160f);
rf.set(px(0.15f), py(-0.45f), px(1.55f), py(0.95f));
path.arcTo(rf, -90f, 180f);
c.drawPath(path, p);
line(c, 0f, 0f, 0f, 1.45f);
if (kind == CLOUD_UP) {
head(c, 0f, 0f, 0f, -1f);
} else {
head(c, 0f, 1.45f, 0f, 1f);
}
break;
}
case GDRIVE:
poly(c, true, -0.45f, -1.25f, 0.45f, -1.25f, 1.45f, 0.5f, 1.0f, 1.25f, -1.0f, 1.25f, -1.45f, 0.5f);
poly(c, true, 0f, -0.45f, 0.55f, 0.5f, -0.55f, 0.5f);
break;
case CANCELX:   // ফাঁকযুক্ত গোল, ভিতরে ক্রস
rf.set(px(-1.45f), py(-1.45f), px(1.45f), py(1.45f));
c.drawArc(rf, -20f, 320f, false, p);
line(c, -0.6f, -0.6f, 0.6f, 0.6f);
line(c, -0.6f, 0.6f, 1.15f, -1.15f);
break;
case HISTORY:
rf.set(px(-1.1f), py(-1.2f), px(1.3f), py(1.2f));
c.drawArc(rf, -160f, 320f, false, p);
head(c, -1.05f, 0.4f, 0f, 1f);
line(c, 0.1f, -0.6f, 0.1f, 0.05f);
line(c, 0.1f, 0.05f, 0.65f, 0.4f);
break;
case TRASHX:
line(c, -1.2f, -0.9f, 1.2f, -0.9f);
line(c, -0.45f, -1.35f, 0.45f, -1.35f);
poly(c, false, -0.9f, -0.9f, -0.9f, 1.35f, 0.9f, 1.35f, 0.9f, -0.9f);
line(c, -0.35f, -0.15f, 0.35f, 0.6f);
line(c, 0.35f, -0.15f, -0.35f, 0.6f);
break;
case XMARK:
line(c, -0.9f, -0.9f, 0.9f, 0.9f);
line(c, 0.9f, -0.9f, -0.9f, 0.9f);
break;
case SWAP:   // শুধু দুই তীর: একটি নিচমুখী, একটি ওপরমুখী (ক্লাউড ছাড়া)
line(c, -0.65f, -1.2f, -0.65f, 1.2f);
head(c, -0.65f, 1.2f, 0f, 1f);
line(c, 0.65f, 1.2f, 0.65f, -1.2f);
head(c, 0.65f, -1.2f, 0f, -1f);
break;

case SEND:   // কাগজের প্লেন (পাঠানো)
poly(c, true, 1.26f, -1.26f, -1.26f, -0.15f, -0.26f, 0.37f, 0.22f, 1.23f);
line(c, 1.26f, -1.26f, -0.26f, 0.37f);
break;

case TEXT:   // লেখা: বড় "T"
line(c, -1.2f, -1.05f, 1.2f, -1.05f);
line(c, -1.2f, -1.05f, -1.2f, -0.45f);
line(c, 1.2f, -1.05f, 1.2f, -0.45f);
line(c, 0f, -1.05f, 0f, 1.2f);
line(c, -0.5f, 1.2f, 0.5f, 1.2f);
break;

case STICKER: {   // ⭐ সোনালি তারা
starPath(1.55f);
p.setStyle(Paint.Style.FILL);
p.setColor(0xFFFFC83D);
c.drawPath(path, p);
p.setStyle(Paint.Style.STROKE);
p.setColor(0xFFE69B00);
p.setStrokeWidth(s * 0.05f * STROKE_K);
c.drawPath(path, p);
break;
}

default:
break;
}
}
}
BOOKSHELF_EOF
mkdir -p app/src/main/java/com/boighor/app
cat > app/src/main/java/com/boighor/app/SplashView.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.animation.Animator;
import android.animation.AnimatorListenerAdapter;
import android.animation.ValueAnimator;
import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Matrix;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.view.View;
import android.view.animation.AccelerateDecelerateInterpolator;

/**
* অ্যাপ শুরুর ছোট্ট স্প্ল্যাশ: পর্দার মাঝখানে মাঝারি মাপের একটি বই, প্রচ্ছদ ও পাতা উল্টে খুলে যায়,
* তারপর স্প্ল্যাশ মিলিয়ে গিয়ে অ্যাপ দেখা যায়। প্রচ্ছদ দেখা যায় না; শুরু থেকেই পাতা একে একে ধীরে উল্টে যায়।
* পুরোটা প্রায় ১.৯ সেকেন্ড (পাতা ওল্টানো ১.৬৫ + মিলিয়ে যাওয়া ০.২৫ সেকেন্ড); হোম পেজ শুরুর আগেই স্প্ল্যাশ পুরোপুরি শেষ হয়ে যায়।
*
* বদলানোর মতো সংখ্যা: নিচের DURATION (মিলিসেকেন্ড), BOOK_FRACTION (বইয়ের মাপ), রংগুলো।
*/
final class SplashView extends View {
private static final long DURATION = 1650;          // পাতা ওল্টানোর সময় (ms)
private static final long FADE = 250;              // শেষে মিলিয়ে যাওয়ার সময় (ms) — মোট প্রায় ১.৯ সেকেন্ড
private static final float BOOK_FRACTION = 0.40f;  // একটি পাতার প্রস্থ = পর্দার প্রস্থের এতটুকু (মাঝারি)

private static final int COVER = 0xFFE6DEC8;   // পেছনের পাতার কিনারা (প্রচ্ছদের সবুজ আর দেখা যায় না)
private static final int COVER_INSIDE = 0xFFDCE9E2;
private static final int GOLD = 0xFFE8C26A;
private static final int PAGE = 0xFFFBF7EC;
private static final int PAGE_LINE = 0xFFD2CBB9;

private final int bg;
private final float d;
private final Paint p = new Paint(Paint.ANTI_ALIAS_FLAG);
private final Path path = new Path();
private final RectF rf = new RectF();
private final Matrix m = new Matrix();
private final float[] src = new float[8];
private final float[] dst = new float[8];
private float t = 0f;

SplashView(Context c, int bg) {
super(c);
this.bg = bg;
d = c.getResources().getDisplayMetrics().density;
setClickable(true);   // স্প্ল্যাশ চলার সময় নিচের পর্দায় স্পর্শ যায় না
}

/** অ্যানিমেশন চালায়; শেষে মিলিয়ে গিয়ে end চালায়। */
void play(final Runnable end) {
ValueAnimator a = ValueAnimator.ofFloat(0f, 1f);
a.setDuration(DURATION);
a.setInterpolator(v -> 0.45f * v + 0.55f * (v * v * (3f - 2f * v)));   // নরম শুরু, নরম শেষ
a.addUpdateListener(x -> {
t = (Float) x.getAnimatedValue();
invalidate();
});
a.addListener(new AnimatorListenerAdapter() {
@Override
public void onAnimationEnd(Animator animation) {
animate().alpha(0f).setDuration(FADE).setInterpolator(new AccelerateDecelerateInterpolator()).withEndAction(end).start();
}
});
a.start();
}

/** a থেকে b-র মধ্যে ০ থেকে ১ (নরম শুরু-শেষ)। */
private static float seg(float v, float a, float b) {
float x = Math.max(0f, Math.min(1f, (v - a) / (b - a)));
return x * x * (3f - 2f * x);
}

@Override
protected void onDraw(Canvas c) {
float w = getWidth();
float h = getHeight();
c.drawColor(bg);
if (w <= 0f || h <= 0f) {
return;
}
float bw = Math.min(w * BOOK_FRACTION, h * 0.28f);   // এক পাতার প্রস্থ
float bh = bw * 1.34f;                               // উচ্চতা
float cx = w / 2f;
float cy = h / 2f - h * 0.02f;

float appear = seg(t, 0f, 0.12f);
float[] th = new float[4];   // চারটি পাতার ঘোরার কোণ (প্রচ্ছদ ছাড়া); একটির পর একটি ধীরে উল্টায়
for (int i = 0; i < 4; i++) {
th[i] = (float) Math.PI * seg(t, 0.06f + 0.14f * i, 0.46f + 0.14f * i);
}
float shift = seg(t, 0.06f, 0.88f);                    // বই মাঝে সরে আসা

float spine = cx - (bw / 2f) * (1f - shift);
float top = cy - bh / 2f;
float bot = cy + bh / 2f;
float ext = 4f * d;   // প্রচ্ছদ পাতার চেয়ে একটু বড়

int layer = c.saveLayerAlpha(0f, 0f, w, h, Math.round(255f * appear));
float sc = 0.86f + 0.14f * appear;
c.scale(sc, sc, cx, cy);

// বইয়ের নিচের নরম ছায়া
p.setStyle(Paint.Style.FILL);
p.setColor(0x26000000);
rf.set(spine - bw * shift - ext, bot + 2f * d, spine + bw + ext, bot + 11f * d);
c.drawRoundRect(rf, 8f * d, 8f * d, p);

// বাম দিকের পেছনের মলাট: বাঁয়ে চলে যাওয়া পাতার নিচে, ডানের মলাটের মতোই চারপাশে একটু বেড়ে থাকে
float lf = 0f;   // বাঁয়ে সবচেয়ে বেশি কতটা পাতা চলে এসেছে (০ থেকে ১)
for (int i = 0; i < 4; i++) {
lf = Math.max(lf, (float) Math.max(0.0, -Math.cos(th[i])));
}
if (lf > 0.01f) {
p.setStyle(Paint.Style.FILL);
p.setColor(COVER);
float lw = (bw - 2f * d) * lf;
rf.set(spine - lw - ext * lf, top - ext, spine + 2f * d, bot + ext);
c.drawRoundRect(rf, 6f * d, 6f * d, p);
}

// ডান দিকের পেছনের মলাট
p.setColor(COVER);
rf.set(spine, top - ext, spine + bw + ext, bot + ext);
c.drawRoundRect(rf, 6f * d, 6f * d, p);

// ডান দিকের পাতা (নিচে সবসময় থাকে)
c.save();
c.translate(spine, top);
drawPageFace(c, bw - 2f * d, bh, false, 0);
c.restore();

// চারটি পাতা একে একে উল্টে বাঁয়ে যায়। যেগুলো এখনো ডানে সেখানে আগের পাতা ওপরে;
// যেগুলো বাঁয়ে চলে গেছে সেখানে পরের পাতা ওপরে — তাই ওল্টানো স্বাভাবিক দেখায়।
for (int i = 3; i >= 0; i--) {
if (Math.cos(th[i]) > 0.0) {
flip(c, spine, top, bot, bw, 0f, th[i], 1 + (i % 2));
}
}
for (int i = 0; i < 4; i++) {
if (Math.cos(th[i]) <= 0.0) {
flip(c, spine, top, bot, bw, 0f, th[i], 1 + (i % 2));
}
}

// মাঝের ভাঁজের হালকা ছায়া
p.setColor(0x33000000);
c.drawRect(spine - 1f * d, top, spine + 1f * d, bot, p);

c.restoreToCount(layer);
}

/** একটি পাতা/প্রচ্ছদ ভাঁজ (spine) ঘিরে theta (০ থেকে π) কোণে ঘোরানো অবস্থায় আঁকে। */
private void flip(Canvas c, float spine, float top, float bot, float bw, float ext, float theta, int kind) {
float cs = (float) Math.cos(theta);
float sn = (float) Math.sin(theta);
if (Math.abs(cs) < 0.03f) {
return;   // ঠিক খাড়া অবস্থায় দেখা যায় না
}
float wLocal = bw + ext - (kind == 0 ? 0f : 2f * d);
float hLocal = (bot - top) + 2f * ext;
float tp = top - ext;
float bt = bot + ext;
float lift = (bot - top) * 0.05f * sn;
float xe = spine + wLocal * cs;

src[0] = 0f;      src[1] = 0f;
src[2] = wLocal;  src[3] = 0f;
src[4] = wLocal;  src[5] = hLocal;
src[6] = 0f;      src[7] = hLocal;
dst[0] = spine;   dst[1] = tp;
dst[2] = xe;      dst[3] = tp - lift;
dst[4] = xe;      dst[5] = bt + lift;
dst[6] = spine;   dst[7] = bt;
if (!m.setPolyToPoly(src, 0, dst, 0, 4)) {
return;
}
c.save();
c.concat(m);
boolean front = cs > 0f;
if (kind == 0) {
if (front) {
drawCoverFront(c, wLocal, hLocal);
} else {
drawCoverInside(c, wLocal, hLocal);
}
} else {
if (front) {
drawPageFace(c, wLocal, hLocal, true, kind == 1 ? 1 : 3);
} else {
// পাতার উল্টো পিঠ আয়নার মতো উল্টে দেখায়, তাই আগে উল্টে এঁকে নিই যেন সোজা পড়া যায়
c.save();
c.scale(-1f, 1f, wLocal / 2f, 0f);
drawPageFace(c, wLocal, hLocal, true, kind == 1 ? 2 : 4);
c.restore();
}
}
// উল্টানোর সময় পাতার গায়ে ছায়া পড়ে
p.setStyle(Paint.Style.FILL);
p.setColor(((int) (sn * 70f) << 24));
rf.set(0f, 0f, wLocal, hLocal);
c.drawRect(rf, p);
c.restore();
}

/** প্রচ্ছদের বাইরের দিক: সবুজ, সোনালি ঘের ও মাঝে সোনালি খোলা-বইয়ের চিহ্ন। */
private void drawCoverFront(Canvas c, float w, float h) {
p.setStyle(Paint.Style.FILL);
p.setColor(COVER);
rf.set(0f, 0f, w, h);
c.drawRoundRect(rf, 6f * d, 6f * d, p);
p.setStyle(Paint.Style.STROKE);
p.setColor(GOLD);
p.setStrokeWidth(1.2f * d);
rf.set(7f * d, 7f * d, w - 7f * d, h - 7f * d);
c.drawRoundRect(rf, 3f * d, 3f * d, p);

float mx = w / 2f;
float my = h * 0.42f;
float r = w * 0.2f;
p.setStrokeWidth(1.6f * d);
c.drawCircle(mx, my, r, p);
path.reset();
path.moveTo(mx, my - r * 0.3f);
path.lineTo(mx - r * 0.7f, my - r * 0.5f);
path.lineTo(mx - r * 0.7f, my + r * 0.4f);
path.lineTo(mx, my + r * 0.6f);
path.lineTo(mx + r * 0.7f, my + r * 0.4f);
path.lineTo(mx + r * 0.7f, my - r * 0.5f);
path.close();
p.setStrokeJoin(Paint.Join.ROUND);
c.drawPath(path, p);
c.drawLine(mx, my - r * 0.3f, mx, my + r * 0.6f, p);
}

/** প্রচ্ছদের ভেতরের দিক: হালকা সবুজ-সাদা। */
private void drawCoverInside(Canvas c, float w, float h) {
p.setStyle(Paint.Style.FILL);
p.setColor(COVER_INSIDE);
rf.set(0f, 0f, w, h);
c.drawRoundRect(rf, 6f * d, 6f * d, p);
p.setStyle(Paint.Style.STROKE);
p.setColor(COVER);
p.setStrokeWidth(1f * d);
rf.set(0.5f * d, 0.5f * d, w - 0.5f * d, h - 0.5f * d);
c.drawRoundRect(rf, 6f * d, 6f * d, p);
}

// =====================================================================
// গোপন লেখা: প্রতিটি পাতায় মোর্স কোডে "SINTHIYA"
// প্রতিটি পাতার সব সারিতেই শুধু এই নামের কোড: জোড় সারিতে S I N T, বিজোড় সারিতে H I Y A (বাঁ থেকে ডানে), এভাবে বারবার।
// বিন্দু (.) = ১ একক দাগ, ড্যাশ (-) = ৩ একক দাগ, একই অক্ষরের দাগের মাঝে ১ একক ফাঁক, অক্ষরের মাঝে ৩ একক ফাঁক।
// আর কোনো লেখা বা এলোমেলো দাগ নেই, তাই স্ক্রিনশট decode করলে শুধুই SINTHIYA পাওয়া যায়।
// =====================================================================
private static final String[] MORSE = {"... .. -. -", ".... .. -.-- .-"};
private static final int[][] SECRET = {layout(MORSE[0]), layout(MORSE[1])};
private static final int ROW_UNITS = 37;   // সবচেয়ে লম্বা গোপন সারির মোট একক (নিচের সারি)

/** মোর্স লেখাকে {শুরু, দৈর্ঘ্য, শুরু, দৈর্ঘ্য ...} (একক হিসেবে) তালিকায় বদলায়। */
private static int[] layout(String m) {
int[] tmp = new int[m.length() * 2];
int n = 0;
int pos = 0;
for (int i = 0; i < m.length(); i++) {
char ch = m.charAt(i);
if (ch == ' ') {
pos += 2;   // অক্ষরের মাঝে মোট ৩ একক ফাঁক (১ আগেই যোগ হয়েছে)
} else {
int len = ch == '-' ? 3 : 1;
tmp[n++] = pos;
tmp[n++] = len;
pos += len + 1;
}
}
return java.util.Arrays.copyOf(tmp, n);
}

/** সারির একটি দাগ (বিন্দু বা ড্যাশ) আঁকে। start, len একক হিসেবে। */
private void mark(Canvas c, float left, float y, float u, float start, float len) {
float half = p.getStrokeWidth() / 2f;
float x0 = left + start * u + half;
float x1 = left + (start + len) * u - half;
if (x1 <= x0) {
x1 = x0 + 0.01f;
}
c.drawLine(x0, y, x1, y, p);
}

/** গোপন সারি আঁকে। */
private void secretRow(Canvas c, int[] seg, float left, float y, float u) {
for (int k = 0; k + 1 < seg.length; k += 2) {
mark(c, left, y, u, seg[k], seg[k + 1]);
}
}

/** পাতা: হালকা ক্রিম রং আর লেখার সারির মতো ধূসর দাগ। face = কোন পাতা (০ থেকে ৪), গোপন সারির জায়গা বদলাতে। */
private void drawPageFace(Canvas c, float w, float h, boolean rounded, int face) {
p.setStyle(Paint.Style.FILL);
p.setColor(PAGE);
rf.set(0f, 0f, w, h);
c.drawRoundRect(rf, rounded ? 3f * d : 2f * d, rounded ? 3f * d : 2f * d, p);
p.setStyle(Paint.Style.STROKE);
p.setStrokeCap(Paint.Cap.ROUND);
p.setStrokeWidth(1.2f * d);
p.setColor(PAGE_LINE);

float left = w * 0.14f;
float u = w * 0.72f / ROW_UNITS;
float y = h * 0.14f;
int i = 0;
while (y < h * 0.88f) {
secretRow(c, SECRET[i % 2], left, y, u);   // প্রতিটি সারিতে শুধুই নামের কোড
y += h * 0.075f;
i++;
}
p.setStrokeCap(Paint.Cap.BUTT);
}
}
BOOKSHELF_EOF
mkdir -p app/src/main/res/mipmap-anydpi-v26
cat > app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml <<'BOOKSHELF_EOF'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_bg" />
    <foreground android:drawable="@drawable/ic_fg" />
</adaptive-icon>
BOOKSHELF_EOF
mkdir -p app/src/main/res/values-night
cat > app/src/main/res/values-night/colors.xml <<'BOOKSHELF_EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="win_bg">#101113</color>
</resources>
BOOKSHELF_EOF
mkdir -p app/src/main/res/values
cat > app/src/main/res/values/colors.xml <<'BOOKSHELF_EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_bg">#2E363A</color>
    <color name="win_bg">#F0F0EC</color>
</resources>
BOOKSHELF_EOF
mkdir -p app/src/main/res/anim
cat > app/src/main/res/anim/page_in.xml <<'BOOKSHELF_EOF'
<?xml version="1.0" encoding="utf-8"?>
<set xmlns:android="http://schemas.android.com/apk/res/android" android:duration="240">
    <alpha android:fromAlpha="0" android:toAlpha="1" />
    <translate android:fromXDelta="12%" android:toXDelta="0" />
</set>
BOOKSHELF_EOF
mkdir -p app/src/main/res/anim
cat > app/src/main/res/anim/page_out.xml <<'BOOKSHELF_EOF'
<?xml version="1.0" encoding="utf-8"?>
<set xmlns:android="http://schemas.android.com/apk/res/android" android:duration="240">
    <alpha android:fromAlpha="1" android:toAlpha="0" />
    <translate android:fromXDelta="0" android:toXDelta="12%" />
</set>
BOOKSHELF_EOF
mkdir -p app/src/main/res/anim
cat > app/src/main/res/anim/page_stay.xml <<'BOOKSHELF_EOF'
<?xml version="1.0" encoding="utf-8"?>
<set xmlns:android="http://schemas.android.com/apk/res/android" android:duration="240">
    <alpha android:fromAlpha="1" android:toAlpha="1" />
    <translate android:fromXDelta="0" android:toXDelta="0" />
</set>
BOOKSHELF_EOF
mkdir -p app/src/main/res/values
cat > app/src/main/res/values/styles.xml <<'BOOKSHELF_EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="AppTheme" parent="android:Theme.Material.Light.NoActionBar">
        <item name="android:windowBackground">@color/win_bg</item>
             <item name="android:windowAnimationStyle">@style/PageAnim</item>
    </style>
         <style name="PageAnim" parent="@android:style/Animation.Activity">
         <item name="android:activityOpenEnterAnimation">@anim/page_in</item>
         <item name="android:activityOpenExitAnimation">@anim/page_stay</item>
         <item name="android:activityCloseEnterAnimation">@anim/page_stay</item>
         <item name="android:activityCloseExitAnimation">@anim/page_out</item>
         </style>
     </resources>
BOOKSHELF_EOF
mkdir -p app/src/main/res/values
cat > app/src/main/res/values/strings.xml <<'BOOKSHELF_EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">Book Shelf</string>
</resources>
BOOKSHELF_EOF
mkdir -p app/src/main/res/values-bn
cat > app/src/main/res/values-bn/strings.xml <<'BOOKSHELF_EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">Book Shelf</string>
</resources>
BOOKSHELF_EOF
