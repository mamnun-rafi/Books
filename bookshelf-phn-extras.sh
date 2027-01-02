#!/usr/bin/env bash
# Book Shelf-এর কোডের দ্বিতীয় অংশ। build.yml এটি দুবার চালায়; রিপোজিটরির মূল ফোল্ডারে রাখুন।
#   bash bookshelf-phn-extras.sh code  -> নিচের "অংশ ক"-র Java ফাইলগুলো বানায়
#   bash bookshelf-phn-extras.sh       -> "অংশ খ": আইকন, শুরুর অ্যানিমেশন, রং, থিম, অ্যাপের নাম, অ্যানিমেশন ফাইল
#
# অংশ ক (এই ফাইলে): Annotations, PageSizes, Palette, PdfView, Permissions, Reorder, ReaderActivity, Shapes, Store, Dup, ReadMode, ViewMenu, Ui, PageCache, Drive, Updater, ShareProvider, Placer, Jobs, JobService
# build.yml-এ আছে: Lang, MainActivity, SettingsActivity, InfoPage, FolderPlan, FolderImport, আর gradle ও manifest
set -e
mkdir -p app/src/main/java/com/boighor/app

# ================================ অংশ ক: Java কোড ================================
if [ "$1" = "code" ]; then
cat > app/src/main/java/com/boighor/app/Annotations.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.graphics.Path;

import java.io.BufferedInputStream;
import java.io.BufferedOutputStream;
import java.io.DataInputStream;
import java.io.DataOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.util.ArrayList;
import java.util.Arrays;

/**
* একটি বইয়ের সব হাতে-আঁকা দাগ (কলম, হাইলাইট, আকার)।
* দাগগুলো আলাদা ফাইলে থাকে, তাই আসল PDF-এর মান একটুও বদলায় না।
* জায়গা মাপা হয় পৃষ্ঠার প্রস্থের তুলনায় (০ থেকে ১), তাই যেকোনো জুমে ঠিক জায়গায় বসে।
*
* সূচি:  ১) একটি দাগ (Stroke)   ২) পূর্বাবস্থা / পুনরায় (undo / redo)   ৩) ফাইলে সেভ ও লোড
*/
final class Annotations {
static final int PENCIL = 1, PEN = 2, HILITE = 3;   // PENCIL শুধু পুরোনো দাগ দেখানোর জন্য রাখা
static final int TEXT = 4, STAMP = 5;               // কিবোর্ডের লেখা ও ⭐ স্টিকার (একটি বিন্দুতে বসে)

// =====================================================================
// ১) একটি দাগ
// =====================================================================
static final class Stroke {
int page;
int kind;
int color;
float width;                 // পৃষ্ঠার প্রস্থের তুলনায়
float[] pts = new float[32]; // x, y, x, y ...
int n;                       // ব্যবহৃত ফ্লোটের সংখ্যা
String text;                 // TEXT / STAMP-এর লেখা (অন্য দাগে null)
float bw, bh;                // TEXT / STAMP-এর আধা-প্রস্থ ও আধা-উচ্চতা (পৃষ্ঠার প্রস্থের তুলনায়)
private Path path;

/** লেখা বা স্টিকার কিনা (এগুলো কাটা যায় না, পুরোটাই মোছে/সরে)। */
boolean isLabel() {
return kind == TEXT || kind == STAMP;
}

void add(float x, float y) {
if (n + 2 > pts.length) {
pts = Arrays.copyOf(pts, pts.length * 2);
}
pts[n++] = x;
pts[n++] = y;
if (path != null) {
path.lineTo(x, y);
}
}

/** সব বিন্দু মুছে ফেলে (আকার আঁকার সময় প্রতিবার নতুন করে বসানোর জন্য)। */
void clear() {
n = 0;
path = null;
}

/** পুরো দাগটিকে (dx, dy) সরায় (বক্স সিলেক্ট করে টানার সময়)। */
void shift(float dx, float dy) {
for (int i = 0; i + 1 < n; i += 2) {
pts[i] += dx;
pts[i + 1] += dy;
}
path = null;
}

Path path() {
if (path == null) {
path = new Path();
if (n >= 2) {
path.moveTo(pts[0], pts[1]);
if (n == 2) {
path.lineTo(pts[0] + 0.00002f, pts[1]);   // একটি ফোঁটা
}
for (int i = 2; i + 1 < n; i += 2) {
path.lineTo(pts[i], pts[i + 1]);
}
}
}
return path;
}

/** (x, y) বিন্দু এই দাগের r দূরত্বের মধ্যে আছে কিনা। */
boolean near(float x, float y, float r) {
if (isLabel()) {
return n >= 2 && Math.abs(x - pts[0]) <= bw + r && Math.abs(y - pts[1]) <= bh + r;
}
float r2 = r * r;
if (n == 2) {
float dx = x - pts[0];
float dy = y - pts[1];
return dx * dx + dy * dy <= r2;
}
for (int i = 2; i + 1 < n; i += 2) {
float x1 = pts[i - 2];
float y1 = pts[i - 1];
float x2 = pts[i];
float y2 = pts[i + 1];
float dx = x2 - x1;
float dy = y2 - y1;
float len2 = dx * dx + dy * dy;
float t = len2 == 0f ? 0f : ((x - x1) * dx + (y - y1) * dy) / len2;
t = Math.max(0f, Math.min(1f, t));
float qx = x1 + t * dx - x;
float qy = y1 + t * dy - y;
if (qx * qx + qy * qy <= r2) {
return true;
}
}
return false;
}

/**
* ইরেজারের জন্য: (x, y)-এর reach দূরত্বের ভেতরের অংশটুকু কেটে বাদ দেয়,
* বাকি অংশগুলো আলাদা আলাদা নতুন দাগ হিসেবে ফেরত দেয় (পুরো দাগ মোছে না)।
* লম্বা সরলরেখার মাঝেও কাটতে পারার জন্য আগে ছোট ছোট বিন্দু বসিয়ে নেয়।
*/
ArrayList<Stroke> cut(float x, float y, float reach) {
ArrayList<Stroke> out = new ArrayList<Stroke>();
float r2 = reach * reach;
float step = Math.max(reach * 0.4f, 0.0015f);

// ১) ঘন করা বিন্দুর তালিকা বানানো
float[] d = new float[Math.max(64, n * 2)];
int m = 0;
for (int i = 0; i + 1 < n; i += 2) {
if (i >= 2) {
float x1 = pts[i - 2];
float y1 = pts[i - 1];
float x2 = pts[i];
float y2 = pts[i + 1];
float len = (float) Math.hypot(x2 - x1, y2 - y1);
int k = (int) (len / step);
for (int j = 1; j <= k; j++) {
float t = (float) j / (k + 1);
d = put(d, m, x1 + t * (x2 - x1), y1 + t * (y2 - y1));
m += 2;
}
}
d = put(d, m, pts[i], pts[i + 1]);
m += 2;
}

// ২) ভেতরের বিন্দু বাদ দিয়ে বাকিগুলো আলাদা টুকরোয় ভাগ করা
Stroke cur = null;
for (int i = 0; i + 1 < m; i += 2) {
float dx = d[i] - x;
float dy = d[i + 1] - y;
if (dx * dx + dy * dy <= r2) {
cur = null;               // এখানে কাটা পড়ল
} else {
if (cur == null) {
cur = new Stroke();
cur.page = page;
cur.kind = kind;
cur.color = color;
cur.width = width;
out.add(cur);
}
cur.add(d[i], d[i + 1]);
}
}
// একটিমাত্র বিন্দুর টুকরো (ছোট ফোঁটা) রাখা হয় না
for (int i = out.size() - 1; i >= 0; i--) {
if (out.get(i).n < 4) {
out.remove(i);
}
}
return out;
}

private static float[] put(float[] a, int at, float x, float y) {
if (at + 2 > a.length) {
a = Arrays.copyOf(a, a.length * 2);
}
a[at] = x;
a[at + 1] = y;
return a;
}

/** দাগের কোনো অংশ (l,t)-(r,b) আয়তক্ষেত্রের ভেতরে পড়ে কিনা (বক্স সিলেক্টের জন্য)। */
boolean touches(float l, float t, float r, float b) {
if (isLabel()) {
return n >= 2 && pts[0] + bw >= l && pts[0] - bw <= r && pts[1] + bh >= t && pts[1] - bh <= b;
}
for (int i = 0; i + 1 < n; i += 2) {
if (pts[i] >= l && pts[i] <= r && pts[i + 1] >= t && pts[i + 1] <= b) {
return true;
}
}
for (int i = 2; i + 1 < n; i += 2) {
if (segHits(pts[i - 2], pts[i - 1], pts[i], pts[i + 1], l, t, r, b)) {
return true;
}
}
return false;
}

/** একটি সরলরেখা আয়তক্ষেত্রকে ছোঁয় কিনা। */
private static boolean segHits(float x1, float y1, float x2, float y2,
float l, float t, float r, float b) {
float dx = x2 - x1;
float dy = y2 - y1;
float t0 = 0f;
float t1 = 1f;
for (int k = 0; k < 4; k++) {
float p;
float q;
if (k == 0) {
p = -dx;
q = x1 - l;
} else if (k == 1) {
p = dx;
q = r - x1;
} else if (k == 2) {
p = -dy;
q = y1 - t;
} else {
p = dy;
q = b - y1;
}
if (p == 0f) {
if (q < 0f) {
return false;
}
} else {
float u = q / p;
if (p < 0f) {
if (u > t1) {
return false;
}
if (u > t0) {
t0 = u;
}
} else {
if (u < t0) {
return false;
}
if (u < t1) {
t1 = u;
}
}
}
}
return true;
}
}

// =====================================================================
// ২) পূর্বাবস্থা / পুনরায়
// =====================================================================
private static final int OP_ADD = 0, OP_ERASE = 1, OP_MOVE = 2;

/** পূর্বাবস্থার জন্য একটি কাজের হিসাব। */
private static final class Op {
int type;        // OP_ADD = দাগ যোগ, OP_ERASE = দাগ মোছা, OP_MOVE = দাগ সরানো
float dx, dy;    // OP_MOVE-এর জন্য মোট কতটা সরেছে
ArrayList<Stroke> list = new ArrayList<Stroke>();     // যোগ / মোছা / সরানো দাগ
ArrayList<Stroke> pieces = new ArrayList<Stroke>();   // OP_ERASE-এ ইরেজারের পর বেঁচে থাকা টুকরো
}

final ArrayList<Stroke> strokes = new ArrayList<Stroke>();
private final ArrayList<Op> undoList = new ArrayList<Op>();
private final ArrayList<Op> redoList = new ArrayList<Op>();
private final File file;

Annotations(File f) {
file = f;
load();
}

private void push(Op o) {
undoList.add(o);
redoList.clear();   // নতুন কাজ করলে "পুনরায়"-এর তালিকা শেষ
}

void recordAdd(Stroke s) {
Op o = new Op();
o.type = OP_ADD;
o.list.add(s);
push(o);
}

/** একটানে বসানো অনেকগুলো দাগ (স্টিকার টানলে) একসঙ্গে একটি কাজ হিসেবে গোনা হয়। */
void recordAddAll(ArrayList<Stroke> all) {
if (all.isEmpty()) {
return;
}
Op o = new Op();
o.type = OP_ADD;
o.list.addAll(all);
push(o);
}

/** পুরো দাগ মোছার হিসাব (বাছা দাগ মোছা, পৃষ্ঠা মোছা)। */
void recordErase(ArrayList<Stroke> removed) {
recordErase(removed, new ArrayList<Stroke>());
}

/** ইরেজারের হিসাব: removed = যে দাগগুলো কাটা পড়েছে, pieces = কাটার পর যে টুকরোগুলো রয়ে গেছে। */
void recordErase(ArrayList<Stroke> removed, ArrayList<Stroke> pieces) {
Op o = new Op();
o.type = OP_ERASE;
o.list.addAll(removed);
o.pieces.addAll(pieces);
push(o);
}

void recordMove(ArrayList<Stroke> moved, float dx, float dy) {
Op o = new Op();
o.type = OP_MOVE;
o.dx = dx;
o.dy = dy;
o.list.addAll(moved);
push(o);
}

/**
* ইরেজার: (x, y)-এর r দূরত্বের ভেতরের অংশটুকু শুধু কেটে বাদ দেয়।
* removed = এই টানে যে আসল দাগগুলো কাটা পড়েছে, pieces = কাটার পর যে টুকরোগুলো যোগ হয়েছে।
* (একই টানে আগে বানানো টুকরো আবার কাটা পড়লে সেটা শুধু pieces থেকে বাদ যায়।)
*/
boolean eraseAt(int page, float x, float y, float r, ArrayList<Stroke> removed, ArrayList<Stroke> pieces) {
boolean any = false;
for (int i = strokes.size() - 1; i >= 0; i--) {
Stroke s = strokes.get(i);
float reach = r + s.width / 2f;
if (s.page != page || !s.near(x, y, reach)) {
continue;
}
strokes.remove(i);
if (!pieces.remove(s)) {
removed.add(s);
}
ArrayList<Stroke> parts = s.isLabel() ? new ArrayList<Stroke>() : s.cut(x, y, reach);   // লেখা/স্টিকার পুরোটাই মোছে
strokes.addAll(i, parts);   // আঁকার ক্রম ঠিক রাখতে একই জায়গায় বসায়
pieces.addAll(parts);
any = true;
}
return any;
}

void clearPage(int page) {
ArrayList<Stroke> gone = new ArrayList<Stroke>();
for (int i = strokes.size() - 1; i >= 0; i--) {
if (strokes.get(i).page == page) {
gone.add(strokes.remove(i));
}
}
if (!gone.isEmpty()) {
recordErase(gone);
}
}

private static void shiftAll(ArrayList<Stroke> list, float dx, float dy) {
for (Stroke s : list) {
s.shift(dx, dy);
}
}

boolean undo() {
if (undoList.isEmpty()) {
return false;
}
Op o = undoList.remove(undoList.size() - 1);
if (o.type == OP_ADD) {
strokes.removeAll(o.list);
} else if (o.type == OP_ERASE) {
strokes.removeAll(o.pieces);
strokes.addAll(o.list);
} else {
shiftAll(o.list, -o.dx, -o.dy);
}
redoList.add(o);
return true;
}

boolean redo() {
if (redoList.isEmpty()) {
return false;
}
Op o = redoList.remove(redoList.size() - 1);
if (o.type == OP_ADD) {
strokes.addAll(o.list);
} else if (o.type == OP_ERASE) {
strokes.removeAll(o.list);
strokes.addAll(o.pieces);
} else {
shiftAll(o.list, o.dx, o.dy);
}
undoList.add(o);
return true;
}

// =====================================================================
// ৩) ফাইলে সেভ ও লোড
// =====================================================================
void save() {
try (DataOutputStream o = new DataOutputStream(new BufferedOutputStream(new FileOutputStream(file)))) {
o.writeInt(2);
o.writeInt(strokes.size());
for (Stroke s : strokes) {
o.writeInt(s.page);
o.writeInt(s.kind);
o.writeInt(s.color);
o.writeFloat(s.width);
o.writeInt(s.n);
for (int i = 0; i < s.n; i++) {
o.writeFloat(s.pts[i]);
}
o.writeUTF(s.text == null ? "" : s.text);
o.writeFloat(s.bw);
o.writeFloat(s.bh);
}
} catch (Exception e) {
// সেভ না হলে পরের বার আবার চেষ্টা হবে
}
}

private void load() {
if (!file.exists()) {
return;
}
try (DataInputStream in = new DataInputStream(new BufferedInputStream(new FileInputStream(file)))) {
int ver = in.readInt();
if (ver != 1 && ver != 2) {
return;
}
int count = in.readInt();
for (int k = 0; k < count; k++) {
Stroke s = new Stroke();
s.page = in.readInt();
s.kind = in.readInt();
s.color = in.readInt();
s.width = in.readFloat();
int n = in.readInt();
s.pts = new float[Math.max(32, n)];
for (int i = 0; i < n; i++) {
s.pts[i] = in.readFloat();
}
s.n = n;
if (ver >= 2) {
String t = in.readUTF();
s.text = t.isEmpty() ? null : t;
s.bw = in.readFloat();
s.bh = in.readFloat();
}
strokes.add(s);
}
} catch (Exception e) {
// নষ্ট ফাইল হলে যতটুকু পড়া গেছে ততটুকুই থাকবে
}
}
}
BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/PageSizes.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.graphics.pdf.PdfRenderer;
import android.os.ParcelFileDescriptor;

import java.io.BufferedInputStream;
import java.io.BufferedOutputStream;
import java.io.DataInputStream;
import java.io.DataOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;

/**
* প্রতিটি পৃষ্ঠার মাপ (উচ্চতা ÷ প্রস্থ) একবার মেপে ছোট ফাইলে রেখে দেয়।
*
* কেন দরকার: বই খুলতে হলে সব পৃষ্ঠার মাপ জানতে হয়, আর এটাই ছিল ধীর কাজ (বড় বইয়ে বহু সেকেন্ড)।
* এখন বই যোগ করার সময় (বা পুরোনো বই প্রথমবার খোলার সময়) একবারই মাপা হয়,
* পরে প্রতিবার ফাইল থেকে এক ঝলকে পড়ে নেওয়া হয়, তাই বই সঙ্গে সঙ্গে খোলে।
*/
final class PageSizes {
private static final int VERSION = 1;

interface Progress {
void step(int percent);
}

private PageSizes() {
}

/** সেভ করা মাপ পড়ে। ফাইল না থাকলে বা PDF বদলে গেলে null। */
static float[] read(File pdf, File cache) {
if (!cache.exists()) {
return null;
}
try (DataInputStream in = new DataInputStream(new BufferedInputStream(new FileInputStream(cache)))) {
if (in.readInt() != VERSION) {
return null;
}
long len = in.readLong();
long stamp = in.readLong();
if (len != pdf.length() || stamp != pdf.lastModified()) {
return null;
}
int n = in.readInt();
if (n <= 0 || n > 500000) {
return null;
}
float[] r = new float[n];
for (int i = 0; i < n; i++) {
r[i] = in.readFloat();
if (!(r[i] > 0f)) {
return null;
}
}
return r;
} catch (Exception e) {
return null;
}
}

static void write(File pdf, File cache, float[] r) {
File tmp = new File(cache.getPath() + ".tmp");
try (DataOutputStream o = new DataOutputStream(new BufferedOutputStream(new FileOutputStream(tmp)))) {
o.writeInt(VERSION);
o.writeLong(pdf.length());
o.writeLong(pdf.lastModified());
o.writeInt(r.length);
for (float v : r) {
o.writeFloat(v);
}
} catch (Exception e) {
tmp.delete();
return;
}
cache.delete();
if (!tmp.renameTo(cache)) {
tmp.delete();
}
}

/** খোলা PdfRenderer থেকে সব পৃষ্ঠার মাপ মাপে (এটাই ধীর অংশ)। */
static float[] scan(PdfRenderer renderer, Progress progress) {
int n = renderer.getPageCount();
float[] rt = new float[n];
float prev = 1.414f;
int last = -1;
for (int i = 0; i < n; i++) {
try {
PdfRenderer.Page pg = renderer.openPage(i);
if (pg.getWidth() > 0 && pg.getHeight() > 0) {
prev = (float) pg.getHeight() / pg.getWidth();
}
pg.close();
} catch (Exception e) {
// আগের পৃষ্ঠার মাপই ধরা হবে
}
rt[i] = prev;
if (progress != null) {
int pct = (int) ((i + 1) * 100L / n);
if (pct != last) {
last = pct;
progress.step(pct);
}
}
}
return rt;
}

/** বই যোগ করার সময়: PDF খুলে মাপ মেপে ফাইলে রাখে। সফল হলে true। */
static boolean build(File pdf, File cache, Progress progress) {
ParcelFileDescriptor d = null;
PdfRenderer r = null;
try {
d = ParcelFileDescriptor.open(pdf, ParcelFileDescriptor.MODE_READ_ONLY);
r = new PdfRenderer(d);
if (r.getPageCount() <= 0) {
return false;
}
write(pdf, cache, scan(r, progress));
return true;
} catch (Throwable e) {
return false;
} finally {
try {
if (r != null) {
r.close();
}
if (d != null) {
d.close();
}
} catch (Exception e) {
// ignore
}
}
}
}
BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/Palette.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.app.Activity;
import android.content.Context;
import android.content.SharedPreferences;
import android.content.res.Configuration;
import android.graphics.Typeface;
import android.graphics.drawable.ColorDrawable;
import android.graphics.drawable.GradientDrawable;
import android.view.View;
import android.widget.FrameLayout;
import android.widget.TextView;

/**
* রং (হালকা/গাঢ় থিম) এবং ছোট সাহায্যকারী ফাংশন।
* থিম বদলানোর একমাত্র জায়গা: সেটিংস পাতার "গাঢ় থিম" সুইচ (SettingsActivity)।
*/
final class Palette {
final boolean dark;
final int bg, card, line, text, muted, accent, onAccent;
// নরম রং: title = বইয়ের/বিভাগের/সেটিংসের নাম (একটু উজ্জ্বল), body = বাকি লেখা, sub = হালকা ছোট লেখা।
// text/muted আগের মতোই থাকে, কারণ PDF-এর টুলসের লেখা সেগুলো ব্যবহার করে।
final int title, body, sub;
final int homeBg, bookTop, bookBottom, bookLine;   // হোম পেজের পেছন ও বইয়ের সারির রং

Palette(boolean dark) {
this.dark = dark;
if (dark) {
bg = 0xFF101113;
card = 0xFF1B1D20;
line = 0xFF2C2F34;
text = 0xFFF2F3F5;
muted = 0xFF9EA3AB;
accent = 0xFF3A3A40;      // গাঢ় থিমে সবুজ নয়, ধূসর
onAccent = 0xFFF2F3F5;
title = 0xFFD2D5DA;
body = 0xFFCCCFD4;
sub = 0xFF7F848C;
homeBg = bg;          // গাঢ় থিমে হোম পেজ আগের মতোই
bookTop = 0xFF222428;      // বর্ডারের বদলে পেছন থেকে সামান্য হালকা নরম রঙের কার্ড
bookBottom = 0xFF1C1E21;
bookLine = line;
} else {
bg = 0xFFF6F6F4;
card = 0xFFFFFFFF;
line = 0xFFE3E3DE;
text = 0xFF17181A;
muted = 0xFF6B6F76;
accent = 0xFF1F7A5C;
onAccent = 0xFFFFFFFF;
title = 0xFF2A2C30;
body = 0xFF323438;
sub = 0xFF70747B;
homeBg = 0xFFF0F0EC;       // হালকা থিমে হোম পেজের পেছন: সামান্য off-white (বইয়ের ধূসরের সঙ্গে মেলে)
bookTop = 0xFFF6F6F4;      // আগের পেছনের রং এখন বইয়ের ওপরের অংশে
bookBottom = 0xFFE6E6DF;   // নিচের অংশ একটু গাঢ়, যাতে সাদা পেছন থেকে বই আলাদা বোঝা যায়
bookLine = 0xFFD8D8D0;
}
}

/** সেভ করা থিম পড়ে। কিছু সেভ না থাকলে ফোনের থিম অনুসরণ করে। */
static Palette load(Context c) {
Lang.load(c);   // ভাষাও এখানেই পড়া হয়, তাই প্রতিটি পর্দা আগে ঠিক ভাষা পায়
SharedPreferences p = c.getSharedPreferences("boighor_ui", Context.MODE_PRIVATE);
int night = c.getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK;
boolean systemDark = night == Configuration.UI_MODE_NIGHT_YES;
return new Palette(p.getBoolean("dark", systemDark));
}

/** হালকা <-> গাঢ় বদলায় (এরপর activity.recreate() ডাকতে হবে)। */
void toggle(Context c) {
c.getSharedPreferences("boighor_ui", Context.MODE_PRIVATE)
.edit().putBoolean("dark", !dark).apply();
}

static int dp(Context c, int v) {
return Math.round(v * c.getResources().getDisplayMetrics().density);
}

GradientDrawable box(Context c, int fill, int stroke, int radiusDp) {
GradientDrawable g = new GradientDrawable();
g.setColor(fill);
g.setCornerRadius(dp(c, radiusDp));
if (stroke != 0) {
g.setStroke(dp(c, 1), stroke);
}
return g;
}

/** বইয়ের সারির পেছন: ওপর থেকে নিচে দুই রঙের নরম গ্র্যাডিয়েন্ট (গাঢ় থিমে আগের মতোই এক রং)। */
GradientDrawable bookBox(Context c, int radiusDp) {
GradientDrawable g = new GradientDrawable(GradientDrawable.Orientation.TOP_BOTTOM, new int[]{bookTop, bookBottom});
g.setCornerRadius(dp(c, radiusDp + 4));   // বর্ডার নেই; একটু বড় বাঁকা কোণ
return g;
}

/** স্ট্যাটাস বার, নেভিগেশন বার ও জানালার পেছনের রং থিমের সঙ্গে মেলায়। */
void applyWindow(Activity a) {
applyWindow(a, bg);
}

/** একই কাজ, তবে পেছনের রং নিজে বেছে দেওয়া যায় (হোম পেজ হালকা থিমে সাদা)। */
void applyWindow(Activity a, int color) {
a.getWindow().setStatusBarColor(color);
a.getWindow().setNavigationBarColor(color);
a.getWindow().setBackgroundDrawable(new ColorDrawable(color));   // থিম বদলালে ঝলক না লাগে
int flags = 0;
if (!dark) {
flags = View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR | View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR;
}
a.getWindow().getDecorView().setSystemUiVisibility(flags);
}

/** সাধারণ লেখা। */
static TextView tv(Context c, String s, int sp, int color, boolean bold) {
TextView t = new TextView(c);
t.setText(s);
t.setTextSize(sp);
t.setTextColor(color);
// লেখা মসৃণ: সাব-পিক্সেল ও লিনিয়ার রেন্ডারিং (ওজন ও উজ্জ্বলতা একই থাকে)
t.getPaint().setSubpixelText(true);
t.getPaint().setLinearText(true);
if (bold) {
t.setTypeface(Typeface.create("sans-serif-medium", Typeface.NORMAL));   // মোটা বোল্ড নয়, মাঝারি ওজন
}
return t;
}

/** গোল-কোণা ছোট আইকন বোতাম। */
View iconButton(Context c, int kind, String desc, View.OnClickListener l) {
return iconButton(c, kind, text, desc, l);
}

/** একই বোতাম, তবে আইকনের রং নিজে বেছে দেওয়া যায় (এডিটের সম্পন্ন আর লাল ✕)। */
View iconButton(Context c, int kind, int iconColor, String desc, View.OnClickListener l) {
FrameLayout f = new FrameLayout(c);
f.setBackground(box(c, card, line, 12));
f.addView(new IconView(c, kind, iconColor),
new FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT,
FrameLayout.LayoutParams.MATCH_PARENT));
f.setContentDescription(desc);
f.setOnClickListener(l);
return f;
}

/** সংখ্যা -> লেখা: বাংলা ভাষায় বাংলা অঙ্কে (১২৩), ইংরেজিতে সাধারণ অঙ্কে (123)। */
static String bn(long n) {
String s = Long.toString(n);
if (!Lang.bn) {
return s;
}
StringBuilder b = new StringBuilder();
for (int i = 0; i < s.length(); i++) {
char ch = s.charAt(i);
if (ch >= '0' && ch <= '9') {
b.append((char) ('\u09E6' + (ch - '0')));
} else {
b.append(ch);
}
}
return b.toString();
}
}
BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/PdfView.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.animation.ValueAnimator;
import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.DashPathEffect;
import android.graphics.Matrix;
import android.graphics.Paint;
import android.graphics.RectF;
import android.graphics.Typeface;
import android.graphics.pdf.PdfRenderer;
import android.os.ParcelFileDescriptor;
import android.util.LruCache;
import android.view.GestureDetector;
import android.view.MotionEvent;
import android.view.ScaleGestureDetector;
import android.view.View;
import android.widget.OverScroller;

import java.io.File;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Iterator;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
* PDF-এর সব পৃষ্ঠা লম্বালম্বি সাজিয়ে দেখায়।
*  - দুই আঙুলে জুম, এক আঙুলে স্ক্রল, দুবার ট্যাপে জুম।
*  - জুম করলে শুধু চোখের সামনের অংশ আবার বেশি মানে আঁকা হয়, তাই লেখা সব সময় পরিষ্কার থাকে।
*  - টুল বাছা থাকলে এক আঙুলে কলম / হাইলাইট / ইরেজার / বক্স সিলেক্ট / আকার চলে।
*  - স্ক্রল করার সময় ডান পাশে ছোট ভাসমান হাতল আসে; ধরে টানলে দ্রুত অনেক দূর যাওয়া যায়।
*
* সূচি (এই ফাইলের অংশগুলো):
*   ১) বই খোলা ও বন্ধ করা      ২) মাপজোখ ও স্ক্রল      ৩) পৃষ্ঠা আঁকা
*   ৪) জুমে পরিষ্কার অংশ আঁকা   ৫) টুল ও দাগ            ৬) বক্স সিলেক্ট
*   ৭) দ্রুত-স্ক্রল হাতল        ৮) স্পর্শ
*/
final class PdfView extends View {

// ===== টুলের নাম (ReaderActivity এগুলো ব্যবহার করে) =====
static final int HAND = 0, PEN = 2, HILITE = 3, ERASER = 4, SELECT = 5, SHAPE = 6, TEXT = 7, STICKER = 8;

// ===== বদলানোর মতো সংখ্যা =====
private static final float MAX_SCALE = 6f;            // সর্বোচ্চ জুম
private static final int HANDLE_COLOR = 0xFF3B6FFF;   // দ্রুত-স্ক্রল হাতলের রং
private static final int BUBBLE_COLOR = 0xE6202328;   // হাতলের পাশের পৃষ্ঠা-নম্বর বাক্সের রং
private static final int HANDLE_SHOW_MS = 1300;       // স্ক্রল থামার কতক্ষণ পর হাতল মিলিয়ে যাবে
private static final int HANDLE_HEIGHT_DP = 44;       // হাতলের উচ্চতা
private static final int HANDLE_WIDTH_DP = 8;         // হাতলের প্রস্থ (ধরলে একটু মোটা হয়)
private static final float STAMP_SIZE = 0.06f;        // ⭐ স্টিকারের মাপ (পৃষ্ঠার প্রস্থের ভগ্নাংশ) — মাঝারি, স্থির
private static final float STAMP_GAP = 1.1f;          // টানলে দুই তারার মাঝের ফাঁক (তারার মাপের গুণ)
private static final String STAMP_CHAR = "\u2B50";     // ⭐

interface Host {
void onReady(int pageCount);

void onFailed();

void onPage(int index);

/** প্রথমবার (মাপ জানা নেই) খুলতে একটু সময় লাগবে। */
void onPreparing();

/** লেখা টুলে পৃষ্ঠায় ট্যাপ করলে: কিবোর্ডে লেখা নিয়ে addText() ডাকতে হবে। */
void onTextRequest(int page, float nx, float ny);
}

private static final class Tile {
Bitmap bmp;
float x0, y0, x1, y1;   // পৃষ্ঠার ভেতরের অংশ (জুম ১ ধরে)
float zoom;             // কত জুমে আঁকা হয়েছিল
}

// PdfRenderer একসাথে একটাই কাজ পারে, তাই সব আঁকার কাজ এই একটা থ্রেডে
private final ExecutorService exec = Executors.newSingleThreadExecutor();
// ডিস্ক-ক্যাশ থেকে পাতা পড়ার আলাদা থ্রেড: PDF খোলা বা ভারী আঁকার কাজের জন্য অপেক্ষা করতে হয় না
private final ExecutorService diskExec = Executors.newSingleThreadExecutor();
private volatile boolean closed = false;
private volatile PdfRenderer renderer;
private volatile ParcelFileDescriptor fd;

private Host host;
private Annotations ann;
private int pages = 0;
private float[] ratio = new float[0];   // প্রতি পৃষ্ঠার উচ্চতা / প্রস্থ
private float[] top = new float[0];     // প্রতি পৃষ্ঠার ওপরের দূরত্ব (জুম ১ ধরে)
private float docH = 0f;
private float vw = 0f;                  // পর্দার প্রস্থ = একটি পৃষ্ঠার প্রস্থ (জুম ১)
private float vh = 0f;
private float scale = 1f;
private float fitScale = 1f;      // সাদা মার্জিন বাদ দিলে যত জুম হয়
private float inkCenter = 0.5f;   // লেখার অংশের মাঝখান (পাতার প্রস্থের ভগ্নাংশ)
private boolean marginAsked;
static final int SCROLL = 0, SINGLE = 1, DUAL = 2;
private int mode = SCROLL;
private int row;                 // এক/দুই পাতা মোডে এখনকার সারি
private float sw;                // পর্দার প্রস্থ (vw = পাতার প্রস্থ)
private float[] left = new float[0];
private float hitX, slideX;
private float ky = 1f, rowH, downTy;
private int slideDir;
private Bitmap oldShot;
private android.animation.ValueAnimator slider;
private float twoX, twoY, twoSpan, movedX, movedY, spanNow;   // দুই আঙুলে পাতা উল্টানো
private boolean twoTurn;
private float tx = 0f;
private float ty = 0f;
private int startPage = 0;
private boolean placed = false;
private int lastReported = -1;
private volatile int visFirst = 0;
private volatile int visLast = 0;

private final LruCache<String, Bitmap> base = PageCache.mem();   // সব বইয়ের একই মেমরি-ক্যাশ (বই বন্ধ করলেও থাকে)
private File pageDir;           // পাতার ছবির স্থায়ী ফোল্ডার (ডিস্ক-ক্যাশ)
private String bookKey = "";    // এই বইয়ের পরিচয় (ক্যাশের চাবি)
private int baseW = 0;          // ক্যাশের পাতার প্রস্থ (পিক্সেল)
private final HashSet<Integer> pending = new HashSet<Integer>();
private final HashSet<Integer> failedPages = new HashSet<Integer>();
private final HashMap<Integer, Tile> tiles = new HashMap<Integer, Tile>();
private final ConcurrentHashMap<Integer, Integer> tileReq = new ConcurrentHashMap<Integer, Integer>();
private int tileSeq = 0;

private final float density;
private final float gap;
private final int bgColor;
private final Paint bp = new Paint(Paint.ANTI_ALIAS_FLAG);
private final Paint ph = new Paint();
private final Paint sp = new Paint(Paint.ANTI_ALIAS_FLAG);
private final RectF dst = new RectF();
private final RectF td = new RectF();
private final RectF rf = new RectF();

// টুল
private int tool = HAND;
private int shape = Shapes.STAR;
private int toolColor = 0;
private float toolWidth = 0f;       // কলম/হাইলাইট: পৃষ্ঠার প্রস্থের ভগ্নাংশ; ইরেজার: dp-তে ব্যাসার্ধ
private boolean drawing = false;
private boolean multi = false;      // দুই আঙুলের স্ক্রল/জুম চলছে (যে টুলই থাকুক)
private float mfx = 0f;             // দুই আঙুলের মাঝের বিন্দু (আগের অবস্থান)
private float mfy = 0f;
private Annotations.Stroke live;
private int livePage = -1;
private float lastX = 0f;
private float lastY = 0f;
private float shapeX = 0f;          // আকার আঁকার শুরুর বিন্দু
private float shapeY = 0f;
private boolean shapeMoved = false;
private boolean saveDirty = false;
private final ArrayList<Annotations.Stroke> erased = new ArrayList<Annotations.Stroke>();      // ইরেজারে কাটা পড়া আসল দাগ
private final ArrayList<Annotations.Stroke> erasedNew = new ArrayList<Annotations.Stroke>();   // কাটার পর বেঁচে থাকা টুকরো

// লেখা ও ⭐ স্টিকার
private final ArrayList<Annotations.Stroke> stamped = new ArrayList<Annotations.Stroke>();     // এই টানে বসানো তারা
private float stX = 0f;             // সর্বশেষ তারার জায়গা
private float stY = 0f;
private int txPage = -1;            // লেখা টুলে ট্যাপের জায়গা
private float txPx = 0f;
private float txPy = 0f;
private float txX0 = 0f;
private float txY0 = 0f;
private boolean txMoved = false;
private final Paint lp = new Paint(Paint.ANTI_ALIAS_FLAG);   // লেখা আঁকার কলম
private final Paint mp = new Paint(Paint.ANTI_ALIAS_FLAG);   // লেখা মাপার কলম

// বক্স সিলেক্ট
private final ArrayList<Annotations.Stroke> picked = new ArrayList<Annotations.Stroke>();
private int pickPage = -1;
private boolean marquee = false;    // বক্স টানা চলছে
private boolean moving = false;     // বাছা দাগ টেনে সরানো চলছে
private float mqX0 = 0f;
private float mqY0 = 0f;
private float mqX1 = 0f;
private float mqY1 = 0f;
private float moveDx = 0f;
private float moveDy = 0f;
private final Paint selFill = new Paint();
private final Paint selLine = new Paint(Paint.ANTI_ALIAS_FLAG);
private final Paint ringPaint = new Paint(Paint.ANTI_ALIAS_FLAG);

// দ্রুত-স্ক্রল হাতল
private final float handleH;
private final float handlePad;
private float handleAlpha = 0f;
private boolean handleDrag = false;
private ValueAnimator fade;
private final Paint handlePaint = new Paint(Paint.ANTI_ALIAS_FLAG);
private final Paint bubblePaint = new Paint(Paint.ANTI_ALIAS_FLAG);
private final Paint textPaint = new Paint(Paint.ANTI_ALIAS_FLAG);

private final OverScroller scroller;
private final GestureDetector gd;
private final ScaleGestureDetector sg;
private final Runnable tileJob = this::updateTiles;
private final Runnable saveJob = this::flush;
private final Runnable hideHandle = this::fadeHandle;

PdfView(Context c, int bgColor, int placeholderColor) {
super(c);
this.bgColor = bgColor;
density = c.getResources().getDisplayMetrics().density;
gap = 8f * density;
handleH = HANDLE_HEIGHT_DP * density;
handlePad = 10f * density;
bp.setFilterBitmap(true);
ph.setColor(placeholderColor);
sp.setStyle(Paint.Style.STROKE);
sp.setStrokeJoin(Paint.Join.ROUND);

selFill.setColor(0x221E5EFF);
selLine.setStyle(Paint.Style.STROKE);
selLine.setColor(0xFF1E5EFF);
selLine.setStrokeWidth(2f * density);
selLine.setPathEffect(new DashPathEffect(new float[]{10f * density, 6f * density}, 0f));
ringPaint.setStyle(Paint.Style.STROKE);
ringPaint.setColor(0xFF4A4F57);
ringPaint.setStrokeWidth(1.5f * density);
handlePaint.setColor(HANDLE_COLOR);
bubblePaint.setColor(BUBBLE_COLOR);
textPaint.setColor(Color.WHITE);
textPaint.setTextSize(14f * density);
textPaint.setTextAlign(Paint.Align.CENTER);
textPaint.setTypeface(Typeface.DEFAULT_BOLD);

scroller = new OverScroller(c);

gd = new GestureDetector(c, new GestureDetector.SimpleOnGestureListener() {
@Override
public boolean onDown(MotionEvent e) {
scroller.forceFinished(true);
return true;
}

@Override
public boolean onScroll(MotionEvent e1, MotionEvent e2, float dx, float dy) {
tx -= dx;
ty -= dy;
clamp();
changed();
showHandle();
return true;
}

@Override
public boolean onFling(MotionEvent e1, MotionEvent e2, float vx, float vy) {
if (mode != SCROLL && scale <= 1.01f) {
    boolean across = Math.abs(vx) > Math.abs(vy);
    if (!across && rowH > vh + 1f) {   // লম্বা পাতা: আগে পাতার শেষ পর্যন্ত গড়ায়
        float high = -row * rowH * scale;
        float low = high - (rowH * scale - vh);
        if ((vy < 0f && downTy > low + 4f) || (vy > 0f && downTy < high - 4f)) {
            scroller.fling(Math.round(tx), Math.round(ty), 0, Math.round(vy), 0, 0, Math.round(low), Math.round(high));
            postInvalidateOnAnimation();
            return true;
        }
    }
    turn((across ? vx : vy) < 0f ? 1 : -1);
    return true;
}
if (mode != SCROLL) {
    return true;
}
float minX = Math.min(0f, vw - vw * scale);
float minY = Math.min(0f, vh - docH * scale);
scroller.fling(Math.round(tx), Math.round(ty), Math.round(vx), Math.round(vy),
Math.round(minX), 0, Math.round(minY), 0);
postInvalidateOnAnimation();
return true;
}

@Override
public boolean onDoubleTap(MotionEvent e) {
float rest = mode == SCROLL ? fitScale : 1f;
zoomTo(scale > rest * 1.05f ? rest : 2.5f, e.getX(), e.getY());
return true;
}
});

sg = new ScaleGestureDetector(c, new ScaleGestureDetector.SimpleOnScaleGestureListener() {
@Override
public boolean onScale(ScaleGestureDetector d) {
zoomTo(scale * d.getScaleFactor(), d.getFocusX(), d.getFocusY());
return true;
}
});
}

// =====================================================================
// ১) বই খোলা ও বন্ধ করা
// =====================================================================

/**
* বই খোলে।
* সেভ করা পৃষ্ঠা-মাপ (sizeCache) থাকলে সঙ্গে সঙ্গে পাতা সাজিয়ে দেখায়, PDF খোলা চলে পেছনে।
* না থাকলে (পুরোনো বই, প্রথমবার) একবার মেপে ফাইলে রাখে; পরের বার আর মাপতে হয় না।
*/
void load(final File f, final File sizeCache, String bookId, File pages, int start, Annotations a, Host h) {
host = h;
ann = a;
startPage = start;
bookKey = bookId;
pageDir = pages;

final float[] cached = PageSizes.read(f, sizeCache);
if (cached != null) {
applySizes(cached);          // দ্রুত পথ: মাপ হাতেই আছে
} else if (host != null) {
host.onPreparing();          // ধীর পথ: শুধু একবার
}

exec.execute(() -> {
ParcelFileDescriptor d = null;
PdfRenderer r = null;
try {
d = ParcelFileDescriptor.open(f, ParcelFileDescriptor.MODE_READ_ONLY);
r = new PdfRenderer(d);
int n = r.getPageCount();
if (n <= 0) {
throw new IllegalStateException("no pages");
}
if (closed) {
closeQuietly(r, d);
return;
}
if (cached == null || cached.length != n) {
final float[] fresh = PageSizes.scan(r, null);
PageSizes.write(f, sizeCache, fresh);
post(() -> applySizes(fresh));
}
renderer = r;
fd = d;
postInvalidateOnAnimation();
} catch (Throwable e) {
closeQuietly(r, d);
post(() -> {
if (host != null) {
host.onFailed();
}
});
}
});
}

/** পৃষ্ঠার মাপ পেলে পাতাগুলো সাজায় (UI থ্রেডে)। */
private void applySizes(float[] rt) {
if (closed) {
return;
}
ratio = rt;
pages = rt.length;
layoutPages();
placeStart();
if (host != null) {
host.onReady(pages);
}
postInvalidateOnAnimation();
}

private static void closeQuietly(PdfRenderer r, ParcelFileDescriptor d) {
try {
if (r != null) {
r.close();
}
if (d != null) {
d.close();
}
} catch (Exception e) {
// ignore
}
}

void close() {
closed = true;
removeCallbacks(tileJob);
removeCallbacks(saveJob);
removeCallbacks(hideHandle);
if (fade != null) {
fade.cancel();
}
flush();
exec.execute(() -> closeQuietly(renderer, fd));
exec.shutdown();
diskExec.shutdown();
}

/** জমে থাকা দাগ ফাইলে সেভ করে। */
void flush() {
removeCallbacks(saveJob);
if (saveDirty && ann != null) {
ann.save();
saveDirty = false;
}
}

// =====================================================================
// ২) মাপজোখ ও স্ক্রল
// =====================================================================

@Override
protected void onSizeChanged(int w, int h, int ow, int oh) {
super.onSizeChanged(w, h, ow, oh);
int cur = currentPage();
sw = w;
vh = h;
layoutPages();
if (placed) {
goTo(cur);
} else {
placeStart();
}
}

private void layoutPages() {
if (pages == 0 || sw <= 0f) {
return;
}
top = new float[pages];
float y = 0f;
left = new float[pages];
ky = 1f;
vh = getHeight();
if (mode == SCROLL) {
    vw = sw;
    for (int i = 0; i < pages; i++) {
        top[i] = y;
        y += ratio[i] * vw + gap;
    }
    docH = y - gap;
} else {
    int per = mode == DUAL ? 2 : 1;
    float tall = 0.1f;
    for (int i = 0; i < pages; i++) {
        tall = Math.max(tall, ratio[i]);
    }
    float high = getHeight();
    boolean land = sw > high;
    if (mode == DUAL) {
        vw = sw / 2f;                      // পর্দা সমান দুই ভাগ
        ky = high / (tall * vw);           // পাতা টেনে পুরো উচ্চতায়
    } else {
        vw = land ? sw : Math.min(sw, high / tall);
    }
    vh = high / ky;
    rowH = Math.max(vh, tall * vw);
    for (int i = 0; i < pages; i++) {
        top[i] = (i / per) * rowH + (rowH - ratio[i] * vw) / 2f;
        left[i] = (sw - per * vw) / 2f + (i % per) * vw;
    }
    docH = ((pages + per - 1) / per) * rowH;
}
baseW = PageCache.width(getContext());   // পাতার ছবি সবসময় এই মাপে বানানো ও রাখা হয় (বই যোগের সময়ও একই মাপ)
pending.clear();
failedPages.clear();
tiles.clear();
tileReq.clear();
}

private void placeStart() {
if (!placed && pages > 0 && sw > 0f) {
placed = true;
goTo(startPage);
}
}

private int pageAt(float docY) {
if (mode != SCROLL) {
    int per = mode == DUAL ? 2 : 1;
    return Math.max(0, Math.min((pages - 1) / per * per, (int) ((docY + 1f) / rowH) * per));
}
int lo = 0;
int hi = pages - 1;
while (lo < hi) {
int mid = (lo + hi + 1) >>> 1;
if (top[mid] <= docY) {
lo = mid;
} else {
hi = mid - 1;
}
}
return lo;
}

int currentPage() {
if (pages == 0 || top.length != pages) {
return 0;
}
return mode != SCROLL ? row * (mode == DUAL ? 2 : 1) : pageAt((vh * 0.35f - ty) / scale);
}

void goTo(int i) {
if (pages == 0 || top.length != pages) {
return;
}
i = Math.max(0, Math.min(pages - 1, i));
if (mode == SCROLL) {
    ty = -top[i] * scale;
} else {
    row = i / (mode == DUAL ? 2 : 1);
    ty = -row * rowH * scale;
}
clamp();
changed();
}

int mode() {
return mode;
}

void setMode(int m) {
    int cp = currentPage();
    mode = m;
    scroller.forceFinished(true);
    scale = m == SCROLL ? fitScale : 1f;
    tx = 0f;
    layoutPages();
    goTo(cp);
}

/** এক/দুই পাতা মোডে আগের বা পরের পাতায় যায়। */
private void turn(final int dir) {
    int per = mode == DUAL ? 2 : 1;
    int next = row + dir;
    if (next < 0 || next > (pages - 1) / per) {
        return;
    }
    if (slider != null) {
        slider.cancel();
    }
    oldShot = null;
    slideX = 0f;
    Bitmap shot = null;
    try {
        shot = Bitmap.createBitmap(getWidth(), getHeight(), Bitmap.Config.RGB_565);
        draw(new Canvas(shot));           // আগের পাতার ছবি, যাতে সরে বেরিয়ে যেতে পারে
    } catch (OutOfMemoryError e) {
        // মেমরি কম হলে শুধু নতুন পাতা সরে আসে
    }
    goTo(next * per);
    oldShot = shot;
    slideDir = dir;
    slideX = dir * sw;
    slider = android.animation.ValueAnimator.ofFloat(1f, 0f);
    slider.setDuration(450);
    slider.setInterpolator(new android.view.animation.DecelerateInterpolator(1.6f));
    slider.addUpdateListener(v -> {
        slideX = (Float) v.getAnimatedValue() * dir * sw;
        if (slideX == 0f) {
            oldShot = null;
        }
        invalidate();
    });
    slider.start();
}

private void clamp() {
if (mode != SCROLL) {
    tx = Math.max(sw - sw * scale, Math.min(0f, tx));
    float high = -row * rowH * scale;
    ty = Math.max(high - (rowH * scale - vh), Math.min(high, ty));
    return;
}
// মার্জিন-ছাঁটা অবস্থায় লেখা মাঝখানে স্থির থাকে, পাশে সরে যায় না
if (mode == SCROLL && fitScale > 1f && Math.abs(scale - fitScale) < 0.01f) {
    tx = vw / 2f - inkCenter * vw * scale;
}
float minX = Math.min(0f, vw - vw * scale);
float minY = Math.min(0f, vh - docH * scale);
if (tx < minX) {
tx = minX;
}
if (tx > 0f) {
tx = 0f;
}
if (ty < minY) {
ty = minY;
}
if (ty > 0f) {
ty = 0f;
}
}

private void zoomTo(float ns, float fx, float fy) {
ns = Math.max(1f, Math.min(MAX_SCALE, ns));
float k = ns / scale;
tx = fx - (fx - tx) * k;
ty = fy - (fy - ty) * k;
scale = ns;
clamp();
changed();
}

/** কিছু বদলালে: আবার আঁকে, আর থামলে পরিষ্কার অংশ আঁকার কাজ শুরু করে। */
private void changed() {
postInvalidateOnAnimation();
removeCallbacks(tileJob);
postDelayed(tileJob, 150);
if (pages > 0 && top.length == pages) {
final int cp = currentPage();
if (cp != lastReported) {
lastReported = cp;
post(() -> {
if (host != null) {
host.onPage(cp);
}
});
}
}
}

@Override
public void computeScroll() {
if (scroller.computeScrollOffset()) {
tx = scroller.getCurrX();
ty = scroller.getCurrY();
clamp();
changed();
showHandle();
}
}

// =====================================================================
// ৩) পৃষ্ঠা আঁকা
// =====================================================================

@Override
protected void onDraw(Canvas c) {
c.drawColor(bgColor);
if (pages == 0 || vw <= 0f || top.length != pages || baseW <= 0) {
return;
}
c.save();
c.translate(slideX, 0f);
c.scale(1f, ky);
int first = pageAt(-ty / scale);
int last = first;
for (int i = first; i < pages; i++) {
if (ty + top[i] * scale > vh) {
break;
}
last = i;
}
//  দেখা যাওয়া পাতার সীমা আঁকার আগেই ঠিক করা হয়, নইলে পেছনের কাজ পাতাটিকে "দূরে" ভেবে বাদ দিত
visFirst = first;
visLast = last;
for (int i = first; i <= last; i++) {
float t = ty + top[i] * scale;
float b = t + ratio[i] * vw * scale;
if (b < 0f) {
continue;
}
drawPage(c, i, t, b);
}
for (int k = 1; k <= 2; k++) {
if (last + k < pages) {
requestBase(last + k);
}
}
for (int k = 1; k <= 2; k++) {
if (first - k >= 0) {
requestBase(first - k);
}
}
drawSelectionOverlay(c);
drawEraserRing(c);
if (mode == SCROLL) {
    drawHandle(c);
}
c.restore();
if (oldShot != null) {
    c.drawBitmap(oldShot, slideX - slideDir * sw, 0f, null);
}
}

private void drawPage(Canvas c, int i, float t, float b) {
float l = tx + left[i] * scale;
float r = tx + vw * scale;
dst.set(l, t, r, b);
Bitmap bm = base.get(key(i));
if (bm == null && pageDir != null) {
// স্থায়ী ছবি থাকলে এই ফ্রেমেই পড়ে নেয়: ধূসর "লোড হচ্ছে" ঝলক একেবারেই দেখা যায় না (হাতল টেনে দূরে গেলেও)
bm = PageCache.readDisk(PageCache.file(pageDir, baseW, i));
if (bm != null) {
base.put(key(i), bm);
}
}
if (bm == null && pageDir != null) {
// নতুন ধারালো ছবি তৈরি না হওয়া পর্যন্ত আগের সংস্করণের সেভ করা ছবি দেখায়, তাই ফাঁকা পাতা বা অপেক্ষা থাকে না
final String oldKey = bookKey + "@old:" + i;
bm = base.get(oldKey);
if (bm == null) {
int ow = PageCache.screenWidth(getContext());
if (ow != baseW) {
bm = PageCache.readDisk(PageCache.file(pageDir, ow, i));
if (bm != null) {
base.put(oldKey, bm);
}
}
}
requestBase(i);
}
if (bm != null) {
c.drawBitmap(bm, null, dst, bp);
} else {
c.drawRect(dst, ph);
requestBase(i);
}
Tile tl = tiles.get(i);
if (tl != null && tl.bmp != null) {
td.set(tx + tl.x0 * scale, t + tl.y0 * scale, tx + tl.x1 * scale, t + tl.y1 * scale);
c.drawBitmap(tl.bmp, null, td, bp);
}
if (ann != null) {
drawStrokes(c, i, l, t);
}
}

private void drawStrokes(Canvas c, int page, float l, float t) {
float k = vw * scale;
c.save();
c.translate(l, t);
c.scale(k, k);
c.clipRect(0f, 0f, 1f, ratio[page]);
for (Annotations.Stroke s : ann.strokes) {
if (s.page != page) {
continue;
}
if (s.isLabel()) {
drawLabel(c, s, k);
continue;
}
boolean hl = s.kind == Annotations.HILITE;
sp.setStrokeCap(hl ? Paint.Cap.SQUARE : Paint.Cap.ROUND);
sp.setStrokeWidth(s.width);
sp.setColor(hl ? ((s.color & 0x00FFFFFF) | 0x73000000) : s.color);
c.drawPath(s.path(), sp);
}
c.restore();
}

/** লেখা বা ⭐ আঁকে: canvas এখন পৃষ্ঠার মাপে (০–১) বড় করা, তাই পিক্সেলে ফিরে এসে আঁকা হয় (লেখা সব সময় ধারালো থাকে)। */
private void drawLabel(Canvas c, Annotations.Stroke s, float k) {
if (s.text == null || s.n < 2) {
return;
}
c.save();
c.scale(1f / k, 1f / k);
lp.setTextSize(s.width * k);
lp.setColor(s.color);
Paint.FontMetrics fm = lp.getFontMetrics();
float glyphH = fm.descent - fm.ascent;
float lh = glyphH * 1.1f;
String[] lines = s.text.split("\n", -1);
float wmax = 0f;
for (String ln : lines) {
wmax = Math.max(wmax, lp.measureText(ln));
}
float left = s.pts[0] * k - wmax / 2f;
float topY = s.pts[1] * k - lh * lines.length / 2f;
for (int i = 0; i < lines.length; i++) {
c.drawText(lines[i], left, topY + i * lh + (lh - glyphH) / 2f - fm.ascent, lp);
}
c.restore();
}

private String key(int i) {
return bookKey + "@" + baseW + ":" + i;
}

/**
* পুরো পৃষ্ঠার সাধারণ মানের ছবি (পর্দার প্রস্থের সমান)।
* আগে স্থায়ী ডিস্ক-ক্যাশ দেখে (PDF খোলার অপেক্ষা ছাড়াই সঙ্গে সঙ্গে আসে);
* না থাকলে PDF থেকে এঁকে ডিস্কে রেখে দেয়, তাই একটি পাতা জীবনে একবারই আঁকতে হয়।
*/
private void requestBase(final int i) {
if (baseW <= 0 || pending.contains(i) || failedPages.contains(i) || base.get(key(i)) != null) {
return;
}
pending.add(i);
final int bw = baseW;
final String k = key(i);
final File saved = pageDir == null ? null : PageCache.file(pageDir, bw, i);
final LruCache<String, Bitmap> cache = base;
try {
diskExec.execute(() -> {
if (closed || i < visFirst - 2 || i > visLast + 2) {
deliver(i, k, cache, null, false);
return;
}
Bitmap hit = PageCache.readDisk(saved);
if (hit != null) {
deliver(i, k, cache, hit, false);
return;
}
try {
exec.execute(() -> {
Bitmap bm = null;
boolean bad = false;
if (!closed && i >= visFirst - 2 && i <= visLast + 2) {
try {
PdfRenderer.Page pg = renderer.openPage(i);
int bh = Math.max(1, Math.round(bw * (float) pg.getHeight() / pg.getWidth()));
bm = Bitmap.createBitmap(bw, bh, Bitmap.Config.ARGB_8888);
bm.eraseColor(Color.WHITE);
pg.render(bm, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY);
pg.close();
} catch (Throwable e) {
bm = null;
bad = true;
}
}
if (bm != null && saved != null) {
final Bitmap toSave = bm;
try {
diskExec.execute(() -> PageCache.writeDisk(saved, toSave));
} catch (RuntimeException e) {
// বই বন্ধ হয়ে গেছে; সেভ না হলে পরের বার আবার আঁকা হবে
}
}
deliver(i, k, cache, bm, bad);
});
} catch (RuntimeException e) {
deliver(i, k, cache, null, false);
}
});
} catch (RuntimeException e) {
pending.remove(i);
}
}

/** তৈরি পাতা (বা ব্যর্থতা) মেমরি-ক্যাশে রেখে UI থ্রেডে জানায়। */
private void deliver(final int i, final String k, final LruCache<String, Bitmap> cache,
final Bitmap bm, final boolean bad) {
if (bm != null) {
cache.put(k, bm);
}
post(() -> {
pending.remove(i);
if (bad) {
failedPages.add(i);
}
if (!closed && (bm != null || !bad)) {
postInvalidateOnAnimation();   // বাদ পড়া পাতা আবার চেষ্টা হয়
}
});
}

// =====================================================================
// ৪) জুম করলে পরিষ্কার অংশ আঁকা
// =====================================================================

private void updateTiles() {
if (pages == 0 || top.length != pages || closed) {
return;
}
if (!marginAsked) {
    marginAsked = true;
    exec.execute(this::findMargins);
}
int first = pageAt(-ty / scale);
int last = first;
for (int i = first; i < pages; i++) {
if (ty + top[i] * scale > vh) {
break;
}
last = i;
}
Iterator<Integer> it = tiles.keySet().iterator();
while (it.hasNext()) {
int p = it.next();
if (p < first || p > last) {
it.remove();
}
}
for (int i = first; i <= last; i++) {
requestTile(i);
}
}

/** কয়েকটি পাতা দেখে সব পাতার জন্য একই পাশের মার্জিন ঠিক করে (পেছনের থ্রেডে)। */
private void findMargins() {
    try {
        int n = renderer.getPageCount();
        int samples = Math.min(n, 12);
        int left = 200;
        int right = -1;
        for (int s = 0; s < samples && !closed; s++) {
            PdfRenderer.Page pg = renderer.openPage(samples == 1 ? 0 : s * (n - 1) / (samples - 1));
            int h = Math.max(1, 200 * pg.getHeight() / pg.getWidth());
            Bitmap bm = Bitmap.createBitmap(200, h, Bitmap.Config.ARGB_8888);
            bm.eraseColor(Color.WHITE);
            pg.render(bm, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY);
            pg.close();
            int[] px = new int[200 * h];
            bm.getPixels(px, 0, 200, 0, 0, 200, h);
            bm.recycle();
            for (int x = 0; x < 200; x++) {
                int ink = 0;
                for (int y = 0; y < h && ink < 2; y++) {
                    int c = px[y * 200 + x];
                    if (Color.red(c) + Color.green(c) + Color.blue(c) < 690) {
                        ink++;
                    }
                }
                if (ink >= 2) {
                    left = Math.min(left, x);
                    right = Math.max(right, x);
                }
            }
        }
        if (right <= left) {
            return;
        }
        final float width = (right + 1 - left) / 200f + 0.03f;
        final float center = (left + right + 1) / 400f;
        final float fit = Math.min(1.35f, 1f / width);
        if (fit < 1.04f) {
            return;
        }
        post(() -> {
            boolean untouched = mode == SCROLL && scale == 1f;
            fitScale = fit;
            inkCenter = center;
            if (untouched) {
                ty *= fit;
                scale = fit;
                clamp();
                changed();
            }
        });
    } catch (Throwable e) {
        // মার্জিন মাপা না গেলে আগের মতো পুরো পাতা দেখায়
    }
}

private void requestTile(final int i) {
float pt = ty + top[i] * scale;
float ph2 = ratio[i] * vw;
// এই মুহূর্তে চোখের সামনের অংশ (পৃষ্ঠার ভেতরের মাপে)
float ox = tx + left[i] * scale;
float vx0 = Math.max(0f, -ox / scale);
float vx1 = Math.min(vw, (sw - ox) / scale);
float vy0 = Math.max(0f, -pt / scale);
float vy1 = Math.min(ph2, (vh - pt) / scale);
if (vx1 - vx0 < 2f || vy1 - vy0 < 2f) {
return;
}
Tile cur = tiles.get(i);
if (cur != null && Math.abs(cur.zoom - scale) < 0.02f * scale
&& cur.x0 <= vx0 + 0.5f && cur.x1 >= vx1 - 0.5f
&& cur.y0 <= vy0 + 0.5f && cur.y1 >= vy1 - 0.5f) {
return;   // আগের আঁকা অংশই যথেষ্ট
}
float mx = vw * 0.15f / scale;
float my = vh * 0.4f / scale;   // ওপর-নিচে বেশি আগে থেকে আঁকা, সরালে কম ঘোলা দেখায়
final float x0 = Math.max(0f, vx0 - mx);
final float x1 = Math.min(vw, vx1 + mx);
final float y0 = Math.max(0f, vy0 - my);
final float y1 = Math.min(ph2, vy1 + my);
final float z = scale;
final int token = ++tileSeq;
tileReq.put(i, token);
final float width = vw;
exec.execute(() -> {
if (closed || i < visFirst - 1 || i > visLast + 1) {
return;
}
Integer now = tileReq.get(i);
if (now == null || now.intValue() != token) {
return;   // নতুন অনুরোধ এসে গেছে
}
Bitmap bm = null;
try {
int bw = Math.max(1, Math.round((x1 - x0) * z));
int bh = Math.max(1, Math.round((y1 - y0) * z));
bm = Bitmap.createBitmap(bw, bh, Bitmap.Config.ARGB_8888);
bm.eraseColor(Color.WHITE);
PdfRenderer.Page pg = renderer.openPage(i);
float k = (width * z) / pg.getWidth();
Matrix m = new Matrix();
m.setScale(k, k);
m.postTranslate(-x0 * z, -y0 * z);
pg.render(bm, null, m, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY);
pg.close();
} catch (Throwable e) {
bm = null;
}
final Bitmap fb = bm;
post(() -> {
Integer cur2 = tileReq.get(i);
if (fb != null && cur2 != null && cur2.intValue() == token) {
Tile t = new Tile();
t.bmp = fb;
t.x0 = x0;
t.y0 = y0;
t.x1 = x1;
t.y1 = y1;
t.zoom = z;
tiles.put(i, t);
postInvalidateOnAnimation();
}
});
});
}

// =====================================================================
// ৫) টুল ও দাগ
// =====================================================================

/**
* টুল ঠিক করে।
* color: কলম/হাইলাইট/আকারের রং।
* width: কলম/হাইলাইট/আকারের জন্য পৃষ্ঠার প্রস্থের ভগ্নাংশ; ইরেজারের জন্য dp-তে ব্যাসার্ধ।
*/
void setTool(int t, int color, float width) {
if (t != SELECT) {
clearPick();
}
tool = t;
toolColor = color;
toolWidth = width;
postInvalidateOnAnimation();
}

/** SHAPE টুলে কোন আকার আঁকা হবে (Shapes.LINE, Shapes.STAR ...)। */
void setShape(int s) {
shape = s;
}

boolean undo() {
clearPick();
if (ann != null && ann.undo()) {
markDirty();
postInvalidateOnAnimation();
return true;
}
return false;
}

boolean redo() {
clearPick();
if (ann != null && ann.redo()) {
markDirty();
postInvalidateOnAnimation();
return true;
}
return false;
}

/** এই পৃষ্ঠার সব দাগ মোছে (মোছার বোতাম চেপে ধরলে)। পূর্বাবস্থা দিয়ে ফেরানো যায়। */
void clearCurrentPage() {
if (ann != null && pages > 0) {
clearPick();
ann.clearPage(currentPage());
markDirty();
postInvalidateOnAnimation();
}
}

private void markDirty() {
saveDirty = true;
removeCallbacks(saveJob);
postDelayed(saveJob, 900);
}

/** পর্দার y বিন্দুর নিচে কোন পৃষ্ঠা (ফাঁকা জায়গায় হলে -১)। */
private int hit(float y) {
if (pages == 0 || top.length != pages) {
return -1;
}
float docY = (y - ty) / scale;
int i = pageAt(docY);
if (mode == DUAL && i + 1 < pages && hitX > tx + left[i + 1] * scale) {
    i++;
}
if (docY < top[i] || docY > top[i] + ratio[i] * vw) {
return -1;
}
return i;
}

/** পর্দার x -> পৃষ্ঠার ভেতরের x (০ থেকে ১)। */
private float nx(float x, int page) {
return (x - tx - left[page] * scale) / (vw * scale);
}

/** পর্দার y -> পৃষ্ঠার ভেতরের y (পৃষ্ঠার প্রস্থের তুলনায়)। */
private float ny(float y, int page) {
return ((y - ty) / scale - top[page]) / vw;
}

/** পৃষ্ঠার ভেতরের x -> পর্দার x। */
private float sx(float nx, int page) {
return tx + (left[page] + nx * vw) * scale;
}

/** পৃষ্ঠার ভেতরের y -> পর্দার y। */
private float sy(float ny, int page) {
return ty + (top[page] + ny * vw) * scale;
}

/** (px, py)-এ একটি ⭐ বসায়। */
private void stampAt(float px, float py) {
Annotations.Stroke s = new Annotations.Stroke();
s.page = livePage;
s.kind = Annotations.STAMP;
s.color = 0xFFFFC83D;
s.width = STAMP_SIZE;
s.text = STAMP_CHAR;
s.bw = STAMP_SIZE * 0.55f;
s.bh = STAMP_SIZE * 0.55f;
s.add(px, py);
ann.strokes.add(s);
stamped.add(s);
}

/** আঙুল টানলে সমান ফাঁকে ফাঁকে একের পর এক ⭐ কপি হয়ে বসে যায়। */
private void stampTo(float px, float py) {
float gap = STAMP_SIZE * STAMP_GAP;
float dx = px - stX;
float dy = py - stY;
float dist = (float) Math.hypot(dx, dy);
while (dist >= gap) {
float f = gap / dist;
stX += dx * f;
stY += dy * f;
stampAt(stX, stY);
dx = px - stX;
dy = py - stY;
dist = (float) Math.hypot(dx, dy);
}
}

/** কিবোর্ডে লেখা লেখাটি (x, y)-কে কেন্দ্র ধরে পৃষ্ঠায় বসায়। (ReaderActivity ডাকে) */
void addText(int page, float x, float y, String text) {
if (ann == null || text == null || page < 0 || page >= pages) {
return;
}
String t = text.trim();
if (t.isEmpty()) {
return;
}
if (t.length() > 600) {
t = t.substring(0, 600);
}
Annotations.Stroke s = new Annotations.Stroke();
s.page = page;
s.kind = Annotations.TEXT;
s.color = toolColor;
s.width = toolWidth;
s.text = t;
mp.setTextSize(100f);
String[] lines = t.split("\n", -1);
float wmax = 0f;
for (String ln : lines) {
wmax = Math.max(wmax, mp.measureText(ln));
}
Paint.FontMetrics fm = mp.getFontMetrics();
float lh = (fm.descent - fm.ascent) * 1.1f;
float k = s.width / 100f;
s.bw = wmax * k / 2f;
s.bh = lh * lines.length * k / 2f;
float cx = (s.bw * 2f < 1f) ? Math.max(s.bw, Math.min(1f - s.bw, x)) : 0.5f;
float maxY = ratio[page];
float cy = (s.bh * 2f < maxY) ? Math.max(s.bh, Math.min(maxY - s.bh, y)) : maxY / 2f;
s.add(cx, cy);
ann.strokes.add(s);
ann.recordAdd(s);
markDirty();
postInvalidateOnAnimation();
}

private void eraseAt(float px, float py) {
float r = (toolWidth * density) / (vw * scale);
if (ann.eraseAt(livePage, px, py, r, erased, erasedNew)) {
postInvalidateOnAnimation();
}
}

private boolean beginDraw(float x, float y) {
if (ann == null) {
return false;
}
if (tool == SELECT) {
return beginSelect(x, y);
}
int pg = hit(y);
if (pg < 0) {
return false;
}
float px = nx(x, pg);
float py = ny(y, pg);
if (px < 0f || px > 1f) {
return false;
}
livePage = pg;
lastX = x;
lastY = y;
if (tool == STICKER) {
stamped.clear();
stX = px;
stY = py;
stampAt(px, py);
postInvalidateOnAnimation();
return true;
}
if (tool == TEXT) {
txPage = pg;
txPx = px;
txPy = py;
txX0 = x;
txY0 = y;
txMoved = false;
return true;
}
if (tool == ERASER) {
erased.clear();
erasedNew.clear();
eraseAt(px, py);
postInvalidateOnAnimation();
return true;
}
live = new Annotations.Stroke();
live.page = pg;
live.kind = (tool == HILITE) ? Annotations.HILITE : Annotations.PEN;
live.color = toolColor;
live.width = toolWidth;
live.add(px, py);
ann.strokes.add(live);
shapeX = px;
shapeY = py;
shapeMoved = false;
postInvalidateOnAnimation();
return true;
}

private void moveDraw(float x, float y) {
if (tool == SELECT) {
moveSelect(x, y);
return;
}
if (livePage < 0) {
return;
}
float px = Math.max(0f, Math.min(1f, nx(x, livePage)));
float py = Math.max(0f, Math.min(ratio[livePage], ny(y, livePage)));
if (tool == ERASER) {
lastX = x;
lastY = y;
eraseAt(px, py);
postInvalidateOnAnimation();
return;
}
if (tool == STICKER) {
stampTo(px, py);
postInvalidateOnAnimation();
return;
}
if (tool == TEXT) {
float slop = 12f * density;
if (Math.abs(x - txX0) > slop || Math.abs(y - txY0) > slop) {
txMoved = true;
}
return;
}
if (live == null) {
return;
}
if (tool == SHAPE) {
float th = (8f * density) / (vw * scale);
float ddx = px - shapeX;
float ddy = py - shapeY;
if (!shapeMoved && ddx * ddx + ddy * ddy < th * th) {
return;
}
shapeMoved = true;
Shapes.fill(live, shape, shapeX, shapeY, px, py);
postInvalidateOnAnimation();
return;
}
float dx = x - lastX;
float dy = y - lastY;
if (dx * dx + dy * dy < 4f) {
return;
}
lastX = x;
lastY = y;
live.add(px, py);
postInvalidateOnAnimation();
}

private void endDraw() {
if (tool == SELECT) {
if (marquee) {
finishMarquee();
} else if (moving) {
moving = false;
if (moveDx != 0f || moveDy != 0f) {
ann.recordMove(new ArrayList<Annotations.Stroke>(picked), moveDx, moveDy);
markDirty();
}
}
} else if (tool == ERASER) {
if (!erased.isEmpty()) {
ann.recordErase(new ArrayList<Annotations.Stroke>(erased),
new ArrayList<Annotations.Stroke>(erasedNew));
markDirty();
}
erased.clear();
erasedNew.clear();
} else if (tool == STICKER) {
if (!stamped.isEmpty()) {
ann.recordAddAll(new ArrayList<Annotations.Stroke>(stamped));
markDirty();
}
stamped.clear();
} else if (tool == TEXT) {
if (!txMoved && host != null && txPage >= 0) {
host.onTextRequest(txPage, txPx, txPy);
}
txPage = -1;
} else if (live != null) {
if (tool == SHAPE && !shapeMoved) {
ann.strokes.remove(live);   // শুধু ট্যাপ করলে আকার বসে না
} else {
ann.recordAdd(live);
markDirty();
}
}
live = null;
livePage = -1;
postInvalidateOnAnimation();
}

private void cancelDraw() {
if (tool == SELECT) {
if (moving) {
for (Annotations.Stroke s : picked) {
s.shift(-moveDx, -moveDy);
}
}
marquee = false;
moving = false;
if (picked.isEmpty()) {
pickPage = -1;
}
} else if (tool == ERASER) {
ann.strokes.removeAll(erasedNew);
ann.strokes.addAll(erased);
erased.clear();
erasedNew.clear();
} else if (tool == STICKER) {
ann.strokes.removeAll(stamped);
stamped.clear();
} else if (tool == TEXT) {
txPage = -1;
} else if (live != null) {
ann.strokes.remove(live);
}
live = null;
livePage = -1;
postInvalidateOnAnimation();
}

/** ইরেজার চলার সময় আঙুলের নিচে একটি গোল বৃত্ত দেখায়। */
private void drawEraserRing(Canvas c) {
if (drawing && tool == ERASER && livePage >= 0) {
c.drawCircle(lastX, lastY, toolWidth * density, ringPaint);
}
}

// =====================================================================
// ৬) বক্স সিলেক্ট (দাগ বেছে সরানো বা মোছা)
// =====================================================================

boolean hasPick() {
return !picked.isEmpty();
}

private void clearPick() {
picked.clear();
pickPage = -1;
marquee = false;
moving = false;
postInvalidateOnAnimation();
}

/** বাছা দাগগুলো মোছে (পূর্বাবস্থা দিয়ে ফেরানো যায়)। */
boolean deletePicked() {
if (ann == null || picked.isEmpty()) {
return false;
}
ann.strokes.removeAll(picked);
ann.recordErase(new ArrayList<Annotations.Stroke>(picked));
clearPick();
markDirty();
postInvalidateOnAnimation();
return true;
}

/** বাছা দাগগুলোর সীমানা (পৃষ্ঠার ভেতরের মাপে): o = {বাঁ, ওপর, ডান, নিচ}। */
private boolean normBounds(float[] o) {
if (picked.isEmpty()) {
return false;
}
float l = Float.MAX_VALUE;
float t = Float.MAX_VALUE;
float r = -Float.MAX_VALUE;
float b = -Float.MAX_VALUE;
for (Annotations.Stroke s : picked) {
float ex = s.isLabel() ? s.bw : 0f;
float ey = s.isLabel() ? s.bh : 0f;
for (int i = 0; i + 1 < s.n; i += 2) {
l = Math.min(l, s.pts[i] - ex);
r = Math.max(r, s.pts[i] + ex);
t = Math.min(t, s.pts[i + 1] - ey);
b = Math.max(b, s.pts[i + 1] + ey);
}
}
if (l > r) {
return false;
}
o[0] = l;
o[1] = t;
o[2] = r;
o[3] = b;
return true;
}

/** বাছা দাগের চারপাশের বাক্স, পর্দার মাপে, out-এ বসায়। */
private boolean pickBounds(RectF out) {
if (pickPage < 0 || top.length != pages) {
return false;
}
float[] bb = new float[4];
if (!normBounds(bb)) {
return false;
}
float pad = 10f * density;
out.set(sx(bb[0], pickPage) - pad, sy(bb[1], pickPage) - pad, sx(bb[2], pickPage) + pad, sy(bb[3], pickPage) + pad);
return true;
}

private boolean beginSelect(float x, float y) {
// বাছা দাগের বাক্সের ভেতরে আঙুল পড়লে: টেনে সরানো
if (!picked.isEmpty() && pickBounds(rf) && rf.contains(x, y)) {
moving = true;
moveDx = 0f;
moveDy = 0f;
lastX = x;
lastY = y;
return true;
}
int pg = hit(y);
clearPick();
if (pg < 0) {
return false;   // ফাঁকা জায়গা: স্ক্রল চলবে
}
marquee = true;
pickPage = pg;
mqX0 = x;
mqY0 = y;
mqX1 = x;
mqY1 = y;
postInvalidateOnAnimation();
return true;
}

private void moveSelect(float x, float y) {
if (marquee) {
mqX1 = x;
mqY1 = y;
postInvalidateOnAnimation();
return;
}
if (!moving) {
return;
}
float k = vw * scale;
float dx = (x - lastX) / k;
float dy = (y - lastY) / k;
lastX = x;
lastY = y;
float[] bb = new float[4];
if (normBounds(bb) && pickPage >= 0) {
// দাগগুলো যেন পৃষ্ঠার বাইরে চলে না যায়
if (bb[2] - bb[0] <= 1f) {
dx = Math.max(-bb[0], Math.min(1f - bb[2], dx));
}
if (bb[3] - bb[1] <= ratio[pickPage]) {
dy = Math.max(-bb[1], Math.min(ratio[pickPage] - bb[3], dy));
}
}
if (dx != 0f || dy != 0f) {
for (Annotations.Stroke s : picked) {
s.shift(dx, dy);
}
moveDx += dx;
moveDy += dy;
postInvalidateOnAnimation();
}
}

/** বক্স টানা শেষ: ভেতরের দাগ বাছে। ছোট ট্যাপ হলে ঠিক আঙুলের নিচের দাগটি বাছে। */
private void finishMarquee() {
marquee = false;
picked.clear();
float minDrag = 10f * density;
boolean tap = Math.abs(mqX1 - mqX0) < minDrag && Math.abs(mqY1 - mqY0) < minDrag;
if (tap) {
float px = nx(mqX1, pickPage);
float py = ny(mqY1, pickPage);
float rad = (16f * density) / (vw * scale);
for (int i = ann.strokes.size() - 1; i >= 0; i--) {
Annotations.Stroke s = ann.strokes.get(i);
if (s.page == pickPage && s.near(px, py, rad + s.width / 2f)) {
picked.add(s);
break;
}
}
} else {
float x0 = nx(Math.min(mqX0, mqX1), pickPage);
float x1 = nx(Math.max(mqX0, mqX1), pickPage);
float y0 = ny(Math.min(mqY0, mqY1), pickPage);
float y1 = ny(Math.max(mqY0, mqY1), pickPage);
for (Annotations.Stroke s : ann.strokes) {
if (s.page == pickPage && s.touches(x0, y0, x1, y1)) {
picked.add(s);
}
}
}
if (picked.isEmpty()) {
pickPage = -1;
}
postInvalidateOnAnimation();
}

/** টানা বক্স বা বাছা দাগের ড্যাশ-দেওয়া সীমানা আঁকে। */
private void drawSelectionOverlay(Canvas c) {
if (tool != SELECT) {
return;
}
if (marquee) {
rf.set(Math.min(mqX0, mqX1), Math.min(mqY0, mqY1), Math.max(mqX0, mqX1), Math.max(mqY0, mqY1));
c.drawRect(rf, selFill);
c.drawRect(rf, selLine);
} else if (!picked.isEmpty() && pickBounds(rf)) {
c.drawRect(rf, selFill);
c.drawRect(rf, selLine);
}
}

// =====================================================================
// ৭) দ্রুত-স্ক্রল হাতল (স্ক্রল করলে ডান পাশে আসে, ধরে টানলে দ্রুত যায়)
// =====================================================================

/** হাতল দেখায়; স্ক্রল থামলে কিছুক্ষণ পর নিজে মিলিয়ে যায়। */
private void showHandle() {
if (docH * scale <= vh * 1.5f) {
return;   // বই খুব ছোট, হাতল লাগে না
}
if (fade != null) {
fade.cancel();
}
handleAlpha = 1f;
removeCallbacks(hideHandle);
if (!handleDrag) {
postDelayed(hideHandle, HANDLE_SHOW_MS);
}
postInvalidateOnAnimation();
}

private void fadeHandle() {
if (handleDrag) {
return;
}
if (fade != null) {
fade.cancel();
}
fade = ValueAnimator.ofFloat(handleAlpha, 0f);
fade.setDuration(350);
fade.addUpdateListener(an -> {
handleAlpha = (Float) an.getAnimatedValue();
invalidate();
});
fade.start();
}

/** হাতলের ওপরের প্রান্ত কোথায় (পর্দার y)। */
private float handleTop() {
float range = docH * scale - vh;
if (range <= 0f) {
return handlePad;
}
float f = Math.max(0f, Math.min(1f, -ty / range));
return handlePad + f * (vh - 2f * handlePad - handleH);
}

private boolean handleHit(float x, float y) {
if (handleAlpha < 0.35f || docH * scale - vh <= 0f) {
return false;
}
float t = handleTop();
return mode == SCROLL && x >= sw - 40f * density && y >= t - 14f * density && y <= t + handleH + 14f * density;
}

/** আঙুল যেখানে, বই সেই অনুপাতে সরে যায়। */
private void dragHandle(float y) {
float range = docH * scale - vh;
if (range <= 0f) {
return;
}
float free = vh - 2f * handlePad - handleH;
float f = (y - handlePad - handleH / 2f) / free;
f = Math.max(0f, Math.min(1f, f));
ty = -f * range;
clamp();
changed();
}

private void drawHandle(Canvas c) {
if (handleAlpha <= 0.01f || docH * scale - vh <= 0f) {
return;
}
float y = handleTop();
float w = (handleDrag ? HANDLE_WIDTH_DP + 4 : HANDLE_WIDTH_DP) * density;
float right = sw - 5f * density;
handlePaint.setAlpha(Math.round(235 * handleAlpha));
rf.set(right - w, y, right, y + handleH);
c.drawRoundRect(rf, w / 2f, w / 2f, handlePaint);
if (handleDrag) {
// ধরে টানার সময় পাশে পৃষ্ঠা নম্বর দেখায়
String t = Palette.bn(currentPage() + 1) + " / " + Palette.bn(pages);
float bw = textPaint.measureText(t) + 28f * density;
float bh = 36f * density;
float by = Math.max(handlePad, Math.min(vh - handlePad - bh, y + handleH / 2f - bh / 2f));
float br = right - w - 12f * density;
rf.set(br - bw, by, br, by + bh);
c.drawRoundRect(rf, bh / 2f, bh / 2f, bubblePaint);
Paint.FontMetrics fm = textPaint.getFontMetrics();
c.drawText(t, rf.centerX(), rf.centerY() - (fm.ascent + fm.descent) / 2f, textPaint);
}
}

// =====================================================================
// ৮) স্পর্শ
// =====================================================================

/** আঙুলগুলোর মাঝের বিন্দু; skip নম্বরের আঙুলটি (উঠে যাচ্ছে) বাদ দিয়ে। */
private void focusOf(MotionEvent e, int skip) {
float sx = 0f;
float sy = 0f;
int n = 0;
for (int i = 0; i < e.getPointerCount(); i++) {
if (i != skip) {
sx += e.getX(i);
sy += e.getY(i);
n++;
}
}
if (n > 0) {
mfx = sx / n;
mfy = sy / n;
}
}

/**
* দুই আঙুলের স্পর্শ: কলম, পেনসিল, ইরেজার, হাইলাইটার — যে টুলই থাকুক
* দুই আঙুলে ওপর-নিচ/ডান-বাম টানলে PDF সরে, আঙুল কাছে-দূরে করলে জুম হয়।
* এক আঙুল আগের মতোই টুলের কাজ করে।
*/
private boolean twoFinger(MotionEvent e, int a) {
if (a == MotionEvent.ACTION_DOWN) {
multi = false;
return false;
}
if (a == MotionEvent.ACTION_POINTER_DOWN) {
if (drawing) {
cancelDraw();   // প্রথম আঙুলের আধা-আঁকা দাগ বাতিল
drawing = false;
}
scroller.forceFinished(true);
multi = true;
focusOf(e, -1);
sg.onTouchEvent(e);
return true;
}
if (!multi) {
return false;
}
if (a == MotionEvent.ACTION_UP || a == MotionEvent.ACTION_CANCEL) {
multi = false;
sg.onTouchEvent(e);
changed();
return true;
}
if (a == MotionEvent.ACTION_POINTER_UP) {
sg.onTouchEvent(e);
focusOf(e, e.getActionIndex());
return true;
}
if (a == MotionEvent.ACTION_MOVE) {
if (e.getPointerCount() >= 2) {
float ox = mfx;
float oy = mfy;
focusOf(e, -1);
tx += mfx - ox;
ty += mfy - oy;
clamp();
sg.onTouchEvent(e);   // জুম: দুই আঙুলের মাঝের বিন্দু ধরে
changed();
showHandle();
invalidate();
}
return true;   // বাকি থাকা এক আঙুল কিছু আঁকে না, সরায়ও না
}
return true;
}

@Override
public boolean onTouchEvent(MotionEvent e) {
if (e.getActionMasked() == MotionEvent.ACTION_DOWN) {
    downTy = ty;
}
if (ky == 1f) {
    return touch(e);
}
MotionEvent t = MotionEvent.obtain(e);
android.graphics.Matrix m = new android.graphics.Matrix();
m.setScale(1f, 1f / ky);
t.transform(m);
boolean used = touch(t);
t.recycle();
return used;
}

private boolean touch(MotionEvent e) {
hitX = e.getX();
if (mode != SCROLL) {
    int act = e.getActionMasked();
    if (act == MotionEvent.ACTION_DOWN) {
        twoTurn = false;
    } else if (e.getPointerCount() >= 2) {
        float mx = (e.getX(0) + e.getX(1)) / 2f;
        float my = (e.getY(0) + e.getY(1)) / 2f;
        float span = (float) Math.hypot(e.getX(0) - e.getX(1), e.getY(0) - e.getY(1));
        if (act == MotionEvent.ACTION_POINTER_DOWN && !twoTurn) {
            twoTurn = true;
            twoX = mx;
            twoY = my;
            twoSpan = span;
        }
        if (act == MotionEvent.ACTION_MOVE) {
            movedX = mx - twoX;
            movedY = my - twoY;
            spanNow = span;
        }
    }
    if (act == MotionEvent.ACTION_POINTER_DOWN && e.getPointerCount() == 2) {
        movedX = 0f;
        movedY = 0f;
        spanNow = twoSpan;
    }
    if (act == MotionEvent.ACTION_UP && twoTurn) {
        twoTurn = false;
        multi = false;
        drawing = false;
        MotionEvent stop = MotionEvent.obtain(e);
        stop.setAction(MotionEvent.ACTION_CANCEL);
        gd.onTouchEvent(stop);   // শেষ আঙুলে যাতে আরেকবার পাতা না উল্টায়
        sg.onTouchEvent(stop);
        stop.recycle();
        float far = Math.abs(movedX) > Math.abs(movedY) ? movedX
        : rowH > vh + 1f ? 0f : movedY;
        if (scale <= 1.01f && Math.abs(far) > 50f * density
                && spanNow > twoSpan * 0.75f && spanNow < twoSpan * 1.3f) {
            turn(far < 0f ? 1 : -1);
        }
        changed();
        return true;
    }
}
int a = e.getActionMasked();

// ক) ডান পাশের দ্রুত-স্ক্রল হাতল (সবার আগে দেখা হয়)
if (handleDrag) {
if (a == MotionEvent.ACTION_MOVE) {
dragHandle(e.getY());
} else if (a == MotionEvent.ACTION_UP || a == MotionEvent.ACTION_CANCEL) {
handleDrag = false;
showHandle();
invalidate();
}
return true;
}
if (a == MotionEvent.ACTION_DOWN && handleHit(e.getX(), e.getY())) {
scroller.forceFinished(true);
handleDrag = true;
showHandle();
dragHandle(e.getY());
return true;
}

// খ) আঁকার টুল (দুই আঙুল হলে স্ক্রল/জুম, এক আঙুলে আঁকা)
if (tool != HAND) {
if (twoFinger(e, a)) {
return true;
}
if (a == MotionEvent.ACTION_DOWN) {
drawing = beginDraw(e.getX(), e.getY());
if (drawing) {
return true;
}
} else if (drawing) {
if (a == MotionEvent.ACTION_MOVE && e.getPointerCount() == 1) {
moveDraw(e.getX(), e.getY());
return true;
}
if (a == MotionEvent.ACTION_UP) {
endDraw();
drawing = false;
return true;
}
if (a == MotionEvent.ACTION_POINTER_DOWN || a == MotionEvent.ACTION_CANCEL) {
cancelDraw();   // দ্বিতীয় আঙুল পড়লে জুম, দাগ বাতিল
drawing = false;
} else {
return true;
}
}
}

// গ) স্ক্রল ও জুম
sg.onTouchEvent(e);
if (!sg.isInProgress()) {
gd.onTouchEvent(e);
}
if (a == MotionEvent.ACTION_UP || a == MotionEvent.ACTION_CANCEL) {
changed();
}
return true;
}
}
BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/Permissions.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.app.Activity;
import android.content.pm.PackageManager;

import java.util.ArrayList;

/**
* অনুমতির তালিকা।
* নিয়ম: কোনো অনুমতি লাগলে অ্যাপ আগে সবগুলো বুঝিয়ে চাইবে, না দিলে এগোতে দেবে না।
* এখন কোনো অনুমতিই লাগে না (বই বাছাই হয় সিস্টেমের ফাইল-পিকারে, তাই তালিকা ফাঁকা)।
* ভবিষ্যতে দরকার হলে শুধু নিচের দুই তালিকায় যোগ করলেই হবে।
*/
final class Permissions {
static final String[] REQUIRED = {};

/** প্রতিটি অনুমতি কেন লাগে, সহজ বাংলায় (REQUIRED-এর একই ক্রমে)। */
static final String[] REASON = {};

static ArrayList<String> missing(Activity a) {
ArrayList<String> m = new ArrayList<String>();
for (String p : REQUIRED) {
if (a.checkSelfPermission(p) != PackageManager.PERMISSION_GRANTED) {
m.add(p);
}
}
return m;
}

static String reason(String perm) {
for (int i = 0; i < REQUIRED.length; i++) {
if (REQUIRED[i].equals(perm) && i < REASON.length) {
return REASON[i];
}
}
return perm;
}
}
BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/Reorder.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.os.Handler;
import android.os.Looper;
import android.view.MotionEvent;
import android.view.View;
import android.widget.LinearLayout;

/**
* চেপে ধরে টেনে তালিকার ক্রম বদলানো (এডিট অবস্থায়: বই ও ফোল্ডার ওপর-নিচে, বিভাগ ডানে-বাঁয়ে)।
*
* কীভাবে কাজ করে: একটি সারি চেপে ধরলে সেটি আঙুলের সঙ্গে সঙ্গে চলে, বাকিগুলো জায়গা ছেড়ে সরে যায়।
* আঙুল তুললে onMoved(আগের জায়গা, নতুন জায়গা) ডাকা হয়; ক্রম সেভ করা আর পর্দা নতুন করে সাজানো ডাকার কাজ।
* তালিকার কিনারার কাছে আঙুল নিলে তালিকা নিজে নিজে স্ক্রল করে।
*
* ব্যবহার: Reorder.attach(সারির বাক্স, তার স্ক্রল, ওপর-নিচ কিনা, (from, to) -> ...);
* সারিগুলো আগে বাক্সে বসিয়ে তারপর attach ডাকতে হয় (সারি নতুন করে সাজালে আবার attach করতে হয়)।
*/
final class Reorder {

/** টানা শেষে ডাকা হয়: from = আগে কততম ছিল, to = এখন কততম হলো (০ থেকে গোনা)। */
interface Moved {
void onMoved(int from, int to);
}

/** এখন টানা চলছে কিনা (তখন বিভাগ বদলের ডানে-বাঁয়ে সোয়াইপ বন্ধ থাকে)। */
static boolean active = false;

private final LinearLayout box;      // যে বাক্সের ভিতরে সারিগুলো আছে
private final View scroller;         // বাক্সটি যে স্ক্রলের ভিতরে (ScrollView বা HorizontalScrollView)
private final boolean vertical;      // true = ওপর-নিচে টানা, false = ডানে-বাঁয়ে
private final Moved moved;
private final Handler handler = new Handler(Looper.getMainLooper());

private View drag;                   // এখন যে সারি টানা হচ্ছে (null = কিছু টানা হচ্ছে না)
private int from;
private int to;
private int[] pos;                   // প্রতিটি সারির শুরুর জায়গা (টানা শুরুর সময়ে)
private int[] size;                  // প্রতিটি সারির দখল করা জায়গা (ফাঁকসহ)
private float startRaw;              // টানা শুরুর সময়ে আঙুলের জায়গা (পর্দায়)
private int startScroll;             // টানা শুরুর সময়ে স্ক্রলের অবস্থান
private float lastRaw;               // আঙুলের শেষ জায়গা
private boolean scrolling;           // নিজে নিজে স্ক্রল চলছে কিনা

private Reorder(LinearLayout box, View scroller, boolean vertical, Moved moved) {
this.box = box;
this.scroller = scroller;
this.vertical = vertical;
this.moved = moved;
}

static void attach(LinearLayout box, View scroller, boolean vertical, Moved moved) {
new Reorder(box, scroller, vertical, moved).bind();
}

private int dp(int v) {
return Palette.dp(box.getContext(), v);
}

private void bind() {
for (int i = 0; i < box.getChildCount(); i++) {
final View v = box.getChildAt(i);
v.setOnTouchListener((x, ev) -> touch(ev));
v.setOnLongClickListener(x -> {
begin(v);
return true;
});
}
}

private boolean touch(MotionEvent ev) {
lastRaw = vertical ? ev.getRawY() : ev.getRawX();
if (drag == null) {
return false;   // টানা শুরু হয়নি: সারির নিজের কাজ (চাপা, চেপে ধরা) আগের মতো চলে
}
int a = ev.getActionMasked();
if (a == MotionEvent.ACTION_MOVE) {
update();
autoScroll();
} else if (a == MotionEvent.ACTION_UP || a == MotionEvent.ACTION_CANCEL) {
finish(a == MotionEvent.ACTION_UP);
}
return true;
}

private int scrollNow() {
return vertical ? scroller.getScrollY() : scroller.getScrollX();
}

/** চেপে ধরা শেষ হলে টানা শুরু: সারিগুলোর জায়গা মেপে রাখে। */
private void begin(View v) {
int n = box.getChildCount();
pos = new int[n];
size = new int[n];
from = -1;
for (int i = 0; i < n; i++) {
View c = box.getChildAt(i);
LinearLayout.LayoutParams lp = (LinearLayout.LayoutParams) c.getLayoutParams();
if (vertical) {
pos[i] = c.getTop();
size[i] = c.getHeight() + lp.topMargin + lp.bottomMargin;
} else {
pos[i] = c.getLeft();
size[i] = c.getWidth() + lp.leftMargin + lp.rightMargin;
}
if (c == v) {
from = i;
}
}
if (from < 0) {
return;
}
to = from;
drag = v;
active = true;
startRaw = lastRaw;
startScroll = scrollNow();
v.getParent().requestDisallowInterceptTouchEvent(true);   // স্ক্রল যেন টান কেড়ে না নেয়
for (int i = 0; i < n; i++) {
box.getChildAt(i).setLayerType(View.LAYER_TYPE_HARDWARE, null);   // টানার সময় GPU-তে মসৃণ
}
v.setTranslationZ(dp(12));
v.animate().scaleX(1.03f).scaleY(1.03f).alpha(0.92f).setDuration(110).start();
autoScroll();
}

/** আঙুলের সঙ্গে সারি সরায়, আর বাকিগুলোকে জায়গা ছেড়ে দিতে সরায়। */
private void update() {
int n = pos.length;
float delta = (lastRaw - startRaw) + (scrollNow() - startScroll);
float lo = pos[0] - pos[from];
float hi = pos[n - 1] + size[n - 1] - size[from] - pos[from];
delta = Math.max(lo, Math.min(hi, delta));
shift(drag, delta);

float center = pos[from] + delta + size[from] / 2f;
int t = 0;
for (int i = 0; i < n; i++) {
if (i != from && pos[i] + size[i] / 2f < center) {
t++;
}
}
if (t == to) {
return;
}
to = t;
for (int i = 0; i < n; i++) {
if (i == from) {
continue;
}
float d = 0f;
if (from < to && i > from && i <= to) {
d = -size[from];
} else if (from > to && i >= to && i < from) {
d = size[from];
}
glide(box.getChildAt(i), d);
}
}

private void shift(View v, float d) {
if (vertical) {
v.setTranslationY(d);
} else {
v.setTranslationX(d);
}
}

private void glide(View v, float d) {
if (vertical) {
v.animate().translationY(d).setDuration(150)
.setInterpolator(new android.view.animation.DecelerateInterpolator()).start();
} else {
v.animate().translationX(d).setDuration(150)
.setInterpolator(new android.view.animation.DecelerateInterpolator()).start();
}
}

// ------------------------------------------------------------ কিনারায় গেলে নিজে নিজে স্ক্রল

/** আঙুল তালিকার কিনারার কাছে থাকলে স্ক্রলের গতি (পিক্সেল); মাঝখানে থাকলে ০। */
private int edgeSpeed() {
int[] loc = new int[2];
scroller.getLocationOnScreen(loc);
float lo = vertical ? loc[1] : loc[0];
float hi = lo + (vertical ? scroller.getHeight() : scroller.getWidth());
float zone = dp(72);
float max = dp(12);
if (lastRaw < lo + zone) {
return -(int) (max * Math.min(1f, (lo + zone - lastRaw) / zone));
}
if (lastRaw > hi - zone) {
return (int) (max * Math.min(1f, (lastRaw - (hi - zone)) / zone));
}
return 0;
}

private void autoScroll() {
if (!scrolling && edgeSpeed() != 0) {
scrolling = true;
scroller.postOnAnimation(tick);
}
}

private final Runnable tick = new Runnable() {
@Override
public void run() {
int sp = drag == null ? 0 : edgeSpeed();
if (sp == 0) {
scrolling = false;
return;
}
if (vertical) {
scroller.scrollBy(0, sp);
} else {
scroller.scrollBy(sp, 0);
}
update();
scroller.postOnAnimation(this);   // প্রতিটি ফ্রেমের সঙ্গে মিলিয়ে স্ক্রল
}
};

// ------------------------------------------------------------ আঙুল তোলা

private void finish(boolean commit) {
final View v = drag;
final int f = from;
final int t = to;
drag = null;
active = false;
v.setPressed(false);
if (commit && t != f) {
// সারিটি নিজের নতুন জায়গায় বসে যায়; তারপর কোনো নতুন করে আঁকা ছাড়াই জায়গা বদলে ক্রম সেভ হয়
float off = 0f;
if (t > f) {
for (int i = f + 1; i <= t; i++) {
off += size[i];
}
} else {
for (int i = t; i < f; i++) {
off -= size[i];
}
}
android.view.ViewPropertyAnimator an = v.animate().scaleX(1f).scaleY(1f).alpha(1f).setDuration(150)
.setInterpolator(new android.view.animation.DecelerateInterpolator());
an = vertical ? an.translationY(off) : an.translationX(off);
an.withEndAction(() -> {
for (int i = 0; i < box.getChildCount(); i++) {
View c = box.getChildAt(i);
c.animate().cancel();
c.setTranslationX(0f);
c.setTranslationY(0f);
}
v.setTranslationZ(0f);
box.removeView(v);
box.addView(v, t);
release();
moved.onMoved(f, t);
}).start();
} else {
// কিছু বদলায়নি: সবাই নিজের জায়গায় ফেরে
for (int i = 0; i < box.getChildCount(); i++) {
glide(box.getChildAt(i), 0f);
}
v.animate().scaleX(1f).scaleY(1f).alpha(1f).setDuration(150).withEndAction(() -> {
v.setTranslationZ(0f);
release();
}).start();
}
}

private void release() {
for (int i = 0; i < box.getChildCount(); i++) {
box.getChildAt(i).setLayerType(View.LAYER_TYPE_NONE, null);
}
}
}

BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/ReaderActivity.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.app.Activity;
import android.content.res.ColorStateList;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.text.InputType;
import android.text.TextUtils;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.SeekBar;
import android.widget.TextView;

import java.io.File;

/**
* বই পড়ার পাতা।
* ওপরের ডানের বোতাম চাপলে স্মার্টবোর্ডের মতো লম্বা টুলবার খোলে:
*   ওপরে: ফেরান / পুনরায় / ইরেজার / মুছুন (মুছুন চেপে ধরলে এই পৃষ্ঠার সব দাগ মোছার অপশন আসে)।
*   তারপর: হাত, কলম, হাইলাইটার, বক্স সিলেক্ট, লেখা (কিবোর্ড), ⭐ স্টিকার আর আকার (লাইন/তীর/বক্স/বৃত্ত),
*   সবার জন্য একটাই রঙের পাতা আর একটাই মাপের স্লাইডার।
*
* সূচি:  ১) বদলানোর মতো সংখ্যা   ২) পর্দা সাজানো   ৩) PdfView-এর খবর
*        ৪) টুল চালু করা   ৫) টুলবারের প্যানেল   ৬) বন্ধ করা
*/
public class ReaderActivity extends Activity implements PdfView.Host {

private static final int MATCH = ViewGroup.LayoutParams.MATCH_PARENT;
private static final int WRAP = ViewGroup.LayoutParams.WRAP_CONTENT;

// =====================================================================
// ১) বদলানোর মতো সংখ্যা — নিজের পছন্দমতো বদলান
// =====================================================================

/** সবার জন্য একটাই রঙের পাতা। */
private static final int[] COLORS = {
0xFF1A1A1A,   // কালো
0xFF1E5EFF,   // নীল
0xFFE5322D,   // লাল
0xFF1E9E5A,   // সবুজ
0xFFF28C28,   // কমলা
0xFFFFE14D,   // হলুদ
0xFFFF8FB8,   // গোলাপি
0xFF8E44AD    // বেগুনি
};
private static final int START_COLOR = 0xFF1A1A1A;   // শুরুতে কোন রং
private static final int START_SIZE = 35;            // শুরুতে স্লাইডার কত (০ থেকে ১০০)
private static final int SLIDER_COLOR = 0xFF3B6FFF;  // স্লাইডারের রং

// স্লাইডার ০ থেকে ১০০ গেলে প্রতিটি টুলের মাপ এই সীমার মধ্যে বদলায়
private static final float PEN_MIN = 0.0015f, PEN_MAX = 0.012f;    // কলম ও আকার (পৃষ্ঠার প্রস্থের ভগ্নাংশ)
private static final float HI_MIN = 0.008f, HI_MAX = 0.045f;       // হাইলাইটার (পৃষ্ঠার প্রস্থের ভগ্নাংশ)
private static final float ERASER_MIN = 8f, ERASER_MAX = 40f;      // ইরেজার (dp-তে ব্যাসার্ধ)
private static final float TXT_MIN = 0.02f, TXT_MAX = 0.08f;       // কিবোর্ডের লেখার অক্ষরের মাপ (পৃষ্ঠার প্রস্থের ভগ্নাংশ)

// টুলের তালিকা: টুল ও আইকন (নামের জন্য নিচের toolName() দেখুন) — ক্রম একই রাখুন
// ইরেজার এখানে নেই: সেটা ওপরের সারিতে "মুছুন"-এর পাশে আছে
private static final int[] TOOLS = {PdfView.HAND, PdfView.PEN, PdfView.HILITE, PdfView.SELECT, PdfView.TEXT, PdfView.STICKER};
private static final int[] TOOL_ICONS = {IconView.HAND, IconView.PENCIL, IconView.HIGHLIGHTER, IconView.SELECT, IconView.TEXT, IconView.STICKER};

// আকারের তালিকা: আকার ও আইকন (নামের জন্য shapeName()) — ত্রিভুজ ও তারা বাদ দেওয়া হয়েছে
private static final int[] SHAPES = {Shapes.LINE, Shapes.ARROW, Shapes.RECT, Shapes.OVAL};
private static final int[] SHAPE_ICONS = {IconView.LINE, IconView.ARROW, IconView.RECT, IconView.OVAL};

private static String toolName(int i) {
switch (i) {
case 0:
return Lang.t("Hand", "হাত");
case 1:
return Lang.t("Pen", "কলম");
case 2:
return Lang.t("Highlight", "হাইলাইট");
case 3:
return Lang.t("Select", "সিলেক্ট");
case 4:
return Lang.t("Text", "লেখা");
default:
return Lang.t("Star", "তারা");
}
}

private static String shapeName(int i) {
switch (i) {
case 0:
return Lang.t("Line", "রেখা");
case 1:
return Lang.t("Arrow", "তীর");
case 2:
return Lang.t("Box", "বক্স");
default:
return Lang.t("Circle", "বৃত্ত");
}
}

// =====================================================================
// অবস্থা
// =====================================================================

private Palette pal;
private Store store;
private Store.Book book;
private PdfView pdf;
private TextView pageInfo;
private TextView loading;
private FrameLayout overlay;
private FrameLayout toolBtn;
private IconView toolIcon;
private int pageCount = 0;

// এখন কোন টুল, কোন আকার, কোন রং, স্লাইডার কত
private int tool = PdfView.HAND;
private int shape = Shapes.RECT;
private int color = START_COLOR;
private int size = START_SIZE;

// প্যানেলের অংশ (ক্লিকে রং বদলানোর জন্য ধরে রাখা)
private Tile[] toolTiles;
private Tile[] shapeTiles;
private Tile undoTile;
private Tile redoTile;
private Tile eraserTile;
private Tile deleteTile;
private View[] dots;
private LinearLayout colorBox;
private LinearLayout sizeBox;
private View preview;
private SeekBar seek;

private int dp(int v) {
return Palette.dp(this, v);
}

// =====================================================================
// ২) পর্দা সাজানো
// =====================================================================

@Override
protected void onCreate(Bundle savedInstanceState) {
super.onCreate(savedInstanceState);
pal = Palette.load(this);
pal.applyWindow(this);
store = Store.get(this);
book = store.book(getIntent().getStringExtra("id"));
if (book == null || book.trashed) {
finish();
return;
}
setContentView(buildRoot());
ReadMode.apply(this);
ViewMenu.attach(this, pal, (FrameLayout) ((android.view.ViewGroup) findViewById(android.R.id.content)).getChildAt(0), pdf);
Annotations ann = new Annotations(store.annFile(book.id));
// মাপের ফাইল থাকলে বই সঙ্গে সঙ্গে খোলে (PageSizes ও PdfView.load দেখুন)
pdf.load(new File(book.file), store.sizeFile(book.id), book.id, store.pageDir(book.id), book.last, ann, this);
startWarm();
}

private View buildRoot() {
FrameLayout root = new FrameLayout(this);
root.setBackgroundColor(pal.bg);
root.setFitsSystemWindows(true);

LinearLayout col = new LinearLayout(this);
col.setOrientation(LinearLayout.VERTICAL);

// ওপরের লাইন: ফিরে যান | নাম | পৃষ্ঠা | টুল বোতাম
LinearLayout bar = new LinearLayout(this);
bar.setGravity(Gravity.CENTER_VERTICAL);
bar.setPadding(dp(10), dp(8), dp(10), dp(8));
bar.addView(pal.iconButton(this, IconView.BACK, Lang.t("Back", "ফিরে যান"), v -> finish()),
new LinearLayout.LayoutParams(dp(40), dp(40)));

TextView title = Palette.tv(this, book.title, 16, pal.title, true);
title.setSingleLine(true);
title.setEllipsize(TextUtils.TruncateAt.END);
title.setPadding(dp(12), 0, dp(8), 0);
bar.addView(title, new LinearLayout.LayoutParams(0, WRAP, 1f));

pageInfo = Palette.tv(this, "", 14, pal.muted, false);
pageInfo.setPadding(dp(8), dp(8), dp(12), dp(8));
pageInfo.setOnClickListener(v -> askPage());
bar.addView(pageInfo, new LinearLayout.LayoutParams(WRAP, WRAP));

toolIcon = new IconView(this, IconView.PENCIL, pal.text);
toolBtn = new FrameLayout(this);
toolBtn.setBackground(pal.box(this, pal.card, pal.line, 12));
toolBtn.addView(toolIcon, new FrameLayout.LayoutParams(MATCH, MATCH));
toolBtn.setContentDescription(Lang.t("Drawing Tools", "দাগ ও লেখার টুল"));
toolBtn.setOnClickListener(v -> togglePanel());
bar.addView(toolBtn, new LinearLayout.LayoutParams(dp(40), dp(40)));
col.addView(bar, new LinearLayout.LayoutParams(MATCH, WRAP));

pdf = new PdfView(this, pal.bg, pal.card);
col.addView(pdf, new LinearLayout.LayoutParams(MATCH, 0, 1f));
root.addView(col, new FrameLayout.LayoutParams(MATCH, MATCH));

loading = Palette.tv(this, Lang.t("Opening…", "খোলা হচ্ছে…"), 16, pal.muted, false);
loading.setGravity(Gravity.CENTER);
root.addView(loading, new FrameLayout.LayoutParams(WRAP, WRAP, Gravity.CENTER));

overlay = new FrameLayout(this);
overlay.setVisibility(View.GONE);
overlay.setOnClickListener(v -> hidePanel());
root.addView(overlay, new FrameLayout.LayoutParams(MATCH, MATCH));
return root;
}

// =====================================================================
// ৩) PdfView-এর খবর
// =====================================================================

@Override
public void onReady(int count) {
pageCount = count;
loading.setVisibility(View.GONE);
pageInfo.setText(Palette.bn(pdf.currentPage() + 1) + " / " + Palette.bn(pageCount));
}

@Override
public void onFailed() {
loading.setVisibility(View.VISIBLE);
loading.setText(Lang.t("Could not open this book.\nGo back and try again.", "বইটি খোলা যায়নি।\nফিরে গিয়ে আবার চেষ্টা করুন।"));
}

@Override
public void onPage(int index) {
pageInfo.setText(Palette.bn(index + 1) + " / " + Palette.bn(pageCount));
}

/** শুধু পুরোনো বই প্রথমবার খুললে আসে (নতুন বইয়ের মাপ যোগ করার সময়ই মাপা হয়ে যায়)। */
@Override
public void onPreparing() {
loading.setText(Lang.t("Getting this book ready for the first time…\nThis happens only once.", "বইটি প্রথমবার খোলার জন্য প্রস্তুত হচ্ছে…\nশুধু এই একবারই সময় লাগবে।"));
}

/** লেখা টুলে পৃষ্ঠায় ট্যাপ করলে কিবোর্ড খুলে লেখা নেয়, তারপর সেখানে বসায়। */
@Override
public void onTextRequest(final int page, final float nx, final float ny) {
hidePanel();
Ui.input(this, pal, IconView.TEXT, Lang.t("Add Text", "লেখা যোগ করুন"), null,
Lang.t("Type here…", "এখানে লিখুন…"),
InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES,
Lang.t("Add", "বসান"), s -> pdf.addText(page, nx, ny, s));
}

// পুরোনো বইয়ের জন্য: সব পাতার ছবি পেছনে বসে একবার বানিয়ে রাখে, এরপর থেকে সবই সঙ্গে সঙ্গে খোলে
private final java.util.concurrent.atomic.AtomicBoolean cancelWarm = new java.util.concurrent.atomic.AtomicBoolean(false);

private void startWarm() {
final File dir = store.pageDir(book.id);
final int w = PageCache.width(this);
if (PageCache.isComplete(dir, w)) {
return;
}
final File pdfFile = new File(book.file);
Thread t = new Thread(() -> PageCache.warm(pdfFile, dir, w, null, cancelWarm));
t.setPriority(Thread.MIN_PRIORITY);
t.start();
}

private void askPage() {
if (pageCount == 0) {
return;
}
Ui.input(this, pal, IconView.BOOK, Lang.t("Go to which page?", "কত নম্বর পৃষ্ঠায় যাবেন?"), null,
Palette.bn(1) + " – " + Palette.bn(pageCount),
InputType.TYPE_CLASS_NUMBER, Lang.t("Go", "যান"), s -> {
try {
int n = Integer.parseInt(s.trim());
pdf.goTo(Math.max(1, Math.min(pageCount, n)) - 1);
} catch (Exception e) {
Ui.toast(this, pal, Lang.t("Invalid number", "সংখ্যা ঠিক নেই"), Ui.WARN);
}
});
}

// =====================================================================
// ৪) টুল চালু করা
// =====================================================================

/** এখনকার টুলের জন্য মাপ ঠিক করে PdfView-কে জানায়। */
private void applyTool() {
pdf.setTool(tool, color, currentWidth());
if (tool == PdfView.SHAPE) {
pdf.setShape(shape);
}
boolean on = tool != PdfView.HAND;
toolBtn.setBackground(pal.box(this, on ? pal.accent : pal.card, on ? pal.accent : pal.line, 12));
toolIcon.setColor(on ? pal.onAccent : pal.text);
toolIcon.setKind(topIcon());
}

/** স্লাইডারের মান (০–১০০) থেকে এই টুলের আসল মাপ। */
private float currentWidth() {
float f = size / 100f;
if (tool == PdfView.HILITE) {
return HI_MIN + (HI_MAX - HI_MIN) * f;
}
if (tool == PdfView.ERASER) {
return ERASER_MIN + (ERASER_MAX - ERASER_MIN) * f;
}
if (tool == PdfView.TEXT) {
return TXT_MIN + (TXT_MAX - TXT_MIN) * f;
}
return PEN_MIN + (PEN_MAX - PEN_MIN) * f;
}

/** ওপরের বোতামে এখন যে টুল চালু তার আইকন দেখায়। */
private int topIcon() {
for (int i = 0; i < TOOLS.length; i++) {
if (TOOLS[i] == tool && tool != PdfView.HAND) {
return TOOL_ICONS[i];
}
}
if (tool == PdfView.ERASER) {
return IconView.ERASER;
}
if (tool == PdfView.SHAPE) {
for (int i = 0; i < SHAPES.length; i++) {
if (SHAPES[i] == shape) {
return SHAPE_ICONS[i];
}
}
}
return IconView.PENCIL;
}

// =====================================================================
// ৫) টুলবারের প্যানেল (লম্বা, সরু; ওপরে পূর্বাবস্থা/পুনরায়/মোছা)
// =====================================================================

private static final int GRID_COLS = 2;     // ঘর প্রতি সারিতে কয়টি (দুটি করে)
private static final int CELL_H = 40;       // ঘরের উচ্চতা (dp)
private static final int ICON_DP = 24;      // ঘরের আইকনের মাপ (dp)
private static final int PANEL_W = 250;     // প্যানেলের প্রস্থ (dp)
private static final int DOT = 30;          // রঙের বিন্দুর মাপ (dp)
private static final int DOTS_PER_ROW = 4;  // রঙের সারিতে কয়টি বিন্দু

/** প্যানেলের একটি ঘর: বাঁয়ে আইকন, ডানে ছোট নাম। */
private final class Tile {
final FrameLayout root;
final IconView icon;
final TextView label;
final boolean red;

Tile(int kind, String name, boolean red) {
this.red = red;
root = new FrameLayout(ReaderActivity.this);
LinearLayout row = new LinearLayout(ReaderActivity.this);
row.setGravity(Gravity.CENTER_VERTICAL);
row.setPadding(dp(10), 0, dp(6), 0);
icon = new IconView(ReaderActivity.this, kind, red ? Ui.RED : pal.text);
row.addView(icon, new LinearLayout.LayoutParams(dp(ICON_DP), dp(ICON_DP)));
label = Palette.tv(ReaderActivity.this, name, 12, red ? Ui.RED : pal.text, false);
label.setTypeface(android.graphics.Typeface.create("sans-serif-medium", android.graphics.Typeface.NORMAL));   // বোল্ড নয়, মাঝারি ওজন
label.setSingleLine(true);
label.setEllipsize(TextUtils.TruncateAt.END);
label.setPadding(dp(8), 0, 0, 0);
row.addView(label, new LinearLayout.LayoutParams(0, WRAP, 1f));
root.addView(row, new FrameLayout.LayoutParams(MATCH, MATCH));
root.setContentDescription(name);
mark(false);
}

/** বাছা থাকলে রঙিন ঘর, না থাকলে সাধারণ ঘর। */
void mark(boolean active) {
root.setBackground(pal.box(ReaderActivity.this, active ? pal.accent : pal.bg, 0, 12));
int col = active ? pal.onAccent : (red ? Ui.RED : pal.text);
icon.setColor(col);
label.setTextColor(soften(col, active ? pal.accent : pal.bg));
}

/** নামের রং ঘরের রঙের দিকে সামান্য টেনে একটু কম উজ্জ্বল করে (আইকন আগের মতোই)। */
private int soften(int fg, int bgc) {
float k = 0.18f;
int r = Math.round(android.graphics.Color.red(fg) * (1f - k) + android.graphics.Color.red(bgc) * k);
int g = Math.round(android.graphics.Color.green(fg) * (1f - k) + android.graphics.Color.green(bgc) * k);
int b = Math.round(android.graphics.Color.blue(fg) * (1f - k) + android.graphics.Color.blue(bgc) * k);
return android.graphics.Color.rgb(r, g, b);
}
}

private void togglePanel() {
if (overlay.getVisibility() == View.VISIBLE) {
hidePanel();
} else {
showPanel();
}
}

private void hidePanel() {
overlay.setVisibility(View.GONE);
overlay.removeAllViews();
}

private void showPanel() {
overlay.removeAllViews();

LinearLayout panel = new LinearLayout(this);
panel.setOrientation(LinearLayout.VERTICAL);
panel.setPadding(dp(8), dp(8), dp(8), dp(10));

panel.addView(actionsBlock());            // ওপরে: ফেরান, পুনরায়, ইরেজার, মুছুন
panel.addView(divider());
panel.addView(label(Lang.t("Tools", "টুল")));
panel.addView(toolsGrid());
panel.addView(label(Lang.t("Shapes", "আকৃতি")));
panel.addView(shapesGrid());

colorBox = new LinearLayout(this);
colorBox.setOrientation(LinearLayout.VERTICAL);
colorBox.addView(divider());
colorBox.addView(label(Lang.t("Color", "রং")));
colorBox.addView(colorGrid());
panel.addView(colorBox);

sizeBox = new LinearLayout(this);
sizeBox.setOrientation(LinearLayout.VERTICAL);
sizeBox.addView(label(Lang.t("Size", "মাপ")));
sizeBox.addView(sizeRow());
panel.addView(sizeBox);

int screenW = getResources().getDisplayMetrics().widthPixels;
int w = Math.min(dp(PANEL_W), screenW - dp(20));
// ছোট পর্দায় প্যানেল লম্বা হলে ভেতরে স্ক্রল করা যায়
final int maxH = getResources().getDisplayMetrics().heightPixels - dp(62) - dp(90);
ScrollView box = new ScrollView(this) {
@Override
protected void onMeasure(int widthSpec, int heightSpec) {
super.onMeasure(widthSpec, View.MeasureSpec.makeMeasureSpec(maxH, View.MeasureSpec.AT_MOST));
}
};
box.setVerticalScrollBarEnabled(false);
box.setBackground(pal.box(this, pal.card, pal.line, 18));
box.setClipToOutline(true);
box.setClickable(true);   // প্যানেলের ভেতরে চাপলে বন্ধ হবে না
box.addView(panel, new FrameLayout.LayoutParams(MATCH, WRAP));
FrameLayout.LayoutParams lp = new FrameLayout.LayoutParams(w, WRAP, Gravity.TOP | Gravity.END);
lp.topMargin = dp(62);
lp.rightMargin = dp(10);
overlay.addView(box, lp);
overlay.setVisibility(View.VISIBLE);
refreshPanel();
}

/** টুল/আকার/রং বদলালে প্যানেল নতুন করে না বানিয়ে শুধু বাছাই-চিহ্ন বদলায় (স্লাইডার টানা চলতে থাকে)। */
private void refreshPanel() {
for (int i = 0; i < TOOLS.length; i++) {
toolTiles[i].mark(tool == TOOLS[i]);
}
eraserTile.mark(tool == PdfView.ERASER);
for (int i = 0; i < SHAPES.length; i++) {
shapeTiles[i].mark(tool == PdfView.SHAPE && shape == SHAPES[i]);
}
boolean draws = tool == PdfView.PEN || tool == PdfView.HILITE || tool == PdfView.SHAPE || tool == PdfView.TEXT;
colorBox.setVisibility(draws ? View.VISIBLE : View.GONE);
sizeBox.setVisibility(draws || tool == PdfView.ERASER ? View.VISIBLE : View.GONE);
for (int i = 0; i < dots.length; i++) {
boolean chosen = COLORS[i] == color;
GradientDrawable g = new GradientDrawable();
g.setShape(GradientDrawable.OVAL);
g.setColor(COLORS[i]);
g.setStroke(dp(chosen ? 3 : 1), chosen ? pal.text : pal.line);
dots[i].setBackground(g);
}
updatePreview();
}

// ---------- প্যানেলের অংশ ----------

/**
* সবচেয়ে ওপরের অংশ (দুটি করে): ফেরান | পুনরায়   /   ইরেজার | মুছুন।
* মুছুন: ছোট চাপ = বক্স সিলেক্টে বাছা দাগ মোছা; চেপে ধরা = এই পৃষ্ঠার সব দাগ মোছার অপশন।
*/
private View actionsBlock() {
undoTile = new Tile(IconView.UNDO, Lang.t("Undo", "ফেরান"), false);
undoTile.root.setContentDescription(Lang.t("Undo", "পূর্বাবস্থা"));
undoTile.root.setOnClickListener(v -> {
if (!pdf.undo()) {
Ui.toast(this, pal, Lang.t("Nothing to undo", "ফেরানোর মতো কিছু নেই"), Ui.INFO);
}
});

redoTile = new Tile(IconView.REDO, Lang.t("Redo", "পুনরায়"), false);
redoTile.root.setOnClickListener(v -> {
if (!pdf.redo()) {
Ui.toast(this, pal, Lang.t("Nothing to redo", "আবার করার মতো কিছু নেই"), Ui.INFO);
}
});

eraserTile = new Tile(IconView.ERASER, Lang.t("Eraser", "ইরেজার"), false);
eraserTile.root.setOnClickListener(v -> {
tool = tool == PdfView.ERASER ? PdfView.HAND : PdfView.ERASER;
applyTool();
refreshPanel();
});

deleteTile = new Tile(IconView.TRASH, Lang.t("Delete", "মুছুন"), true);
deleteTile.root.setOnClickListener(v -> {
if (!pdf.deletePicked()) {
Ui.toast(this, pal, Lang.t("Select drawings with Select first. Press and hold to clear the whole page.",
"আগে সিলেক্ট দিয়ে দাগ বেছে নিন। পুরো পৃষ্ঠা মুছতে চেপে ধরুন।"), Ui.INFO);
}
});
deleteTile.root.setOnLongClickListener(v -> {
hidePanel();
Ui.confirm(this, pal,
Lang.t("Clear this page?", "এই পৃষ্ঠার সব দাগ মুছবেন?"),
Lang.t("All drawings on page " + Palette.bn(pdf.currentPage() + 1) + " will be removed. You can bring them back with Undo.",
Palette.bn(pdf.currentPage() + 1) + " নম্বর পৃষ্ঠার সব দাগ মুছে যাবে। “ফেরান” দিয়ে ফেরানো যাবে।"),
Lang.t("Clear Page", "পৃষ্ঠা মুছুন"), Lang.t("Cancel", "থাক"), true,
() -> pdf.clearCurrentPage());
return true;
});
return grid(new View[]{undoTile.root, redoTile.root, eraserTile.root, deleteTile.root});
}

/** টুলের ঘর: হাত, কলম, হাইলাইট, সিলেক্ট, লেখা, ⭐ — দুটি করে সারিতে। */
private View toolsGrid() {
toolTiles = new Tile[TOOLS.length];
View[] cells = new View[TOOLS.length];
for (int i = 0; i < TOOLS.length; i++) {
final int t = TOOLS[i];
toolTiles[i] = new Tile(TOOL_ICONS[i], toolName(i), false);
toolTiles[i].root.setOnClickListener(v -> {
tool = tool == t ? PdfView.HAND : t;
applyTool();
if (tool == PdfView.HAND) {
hidePanel();
} else {
refreshPanel();
}
});
cells[i] = toolTiles[i].root;
}
return grid(cells);
}

/** আকারের ঘর: রেখা, তীর, বক্স, বৃত্ত। */
private View shapesGrid() {
shapeTiles = new Tile[SHAPES.length];
View[] cells = new View[SHAPES.length];
for (int i = 0; i < SHAPES.length; i++) {
final int sh = SHAPES[i];
shapeTiles[i] = new Tile(SHAPE_ICONS[i], shapeName(i), false);
shapeTiles[i].root.setOnClickListener(v -> {
tool = tool == PdfView.SHAPE && shape == sh ? PdfView.HAND : PdfView.SHAPE;
shape = sh;
applyTool();
refreshPanel();
});
cells[i] = shapeTiles[i].root;
}
return grid(cells);
}

/** ঘরগুলো GRID_COLS-টি করে সারিতে সাজায়; শেষ সারির ফাঁকা জায়গা অদৃশ্য ঘরে ভরে। */
private View grid(View[] cells) {
LinearLayout all = new LinearLayout(this);
all.setOrientation(LinearLayout.VERTICAL);
for (int start = 0; start < cells.length; start += GRID_COLS) {
LinearLayout row = new LinearLayout(this);
for (int k = 0; k < GRID_COLS; k++) {
int i = start + k;
View v = i < cells.length ? cells[i] : new View(this);
row.addView(v, cellParams());
}
all.addView(row, new LinearLayout.LayoutParams(MATCH, WRAP));
}
return all;
}

/** সবার জন্য একটাই রঙের পাতা (DOTS_PER_ROW-টি করে সারিতে)। */
private View colorGrid() {
dots = new View[COLORS.length];
LinearLayout all = new LinearLayout(this);
all.setOrientation(LinearLayout.VERTICAL);
all.setPadding(0, dp(2), 0, dp(4));
LinearLayout row = null;
for (int i = 0; i < COLORS.length; i++) {
if (i % DOTS_PER_ROW == 0) {
row = new LinearLayout(this);
row.setGravity(Gravity.CENTER);
all.addView(row, new LinearLayout.LayoutParams(MATCH, WRAP));
}
final int c = COLORS[i];
View dot = new View(this);
dot.setOnClickListener(v -> {
color = c;
applyTool();
refreshPanel();
});
dots[i] = dot;
LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(dp(DOT), dp(DOT));
lp.setMargins(dp(8), dp(4), dp(8), dp(4));
row.addView(dot, lp);
}
return all;
}

/** সবার জন্য একটাই মাপের স্লাইডার, পাশে ছোট নমুনা বিন্দু। */
private View sizeRow() {
LinearLayout row = new LinearLayout(this);
row.setGravity(Gravity.CENTER_VERTICAL);

seek = new SeekBar(this);
seek.setMax(100);
seek.setProgress(size);
seek.setPadding(dp(12), 0, dp(12), 0);
ColorStateList blue = ColorStateList.valueOf(SLIDER_COLOR);
seek.setProgressTintList(blue);
seek.setThumbTintList(blue);
seek.setProgressBackgroundTintList(ColorStateList.valueOf(pal.line));
seek.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
@Override
public void onProgressChanged(SeekBar s, int value, boolean fromUser) {
size = value;
applyTool();
updatePreview();
}

@Override
public void onStartTrackingTouch(SeekBar s) {
}

@Override
public void onStopTrackingTouch(SeekBar s) {
}
});
row.addView(seek, new LinearLayout.LayoutParams(0, dp(36), 1f));

FrameLayout box = new FrameLayout(this);
preview = new View(this);
box.addView(preview, new FrameLayout.LayoutParams(dp(10), dp(10), Gravity.CENTER));
row.addView(box, new LinearLayout.LayoutParams(dp(34), dp(34)));
return row;
}

/** নমুনা বিন্দুর মাপ ও রং এখনকার বাছাইয়ের সঙ্গে মেলায়। */
private void updatePreview() {
if (preview == null) {
return;
}
int d = dp(6 + Math.round(20 * size / 100f));
FrameLayout.LayoutParams lp = new FrameLayout.LayoutParams(d, d, Gravity.CENTER);
preview.setLayoutParams(lp);
GradientDrawable g = new GradientDrawable();
g.setShape(GradientDrawable.OVAL);
g.setColor(tool == PdfView.ERASER ? pal.muted : color);
preview.setBackground(g);
}

// ---------- ছোট সাহায্যকারী ----------

private LinearLayout.LayoutParams cellParams() {
LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, dp(CELL_H), 1f);
lp.setMargins(dp(3), dp(2), dp(3), dp(2));
return lp;
}

private TextView label(String s) {
TextView t = Palette.tv(this, s, 12, pal.muted, true);
t.setTypeface(android.graphics.Typeface.DEFAULT_BOLD);   // PDF টুলসের লেখা আগের মতোই
t.setPadding(dp(6), dp(8), 0, dp(4));
return t;
}

private View divider() {
View v = new View(this);
v.setBackgroundColor(pal.line);
LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(MATCH, 1);
lp.topMargin = dp(8);
lp.bottomMargin = dp(2);
v.setLayoutParams(lp);
return v;
}

// =====================================================================
// ৬) বন্ধ করা
// =====================================================================

@Override
public void onBackPressed() {
if (overlay != null && overlay.getVisibility() == View.VISIBLE) {
hidePanel();
} else {
super.onBackPressed();
}
}

@Override
protected void onPause() {
super.onPause();
if (pdf != null && book != null) {
pdf.flush();
if (pageCount > 0) {
book.last = pdf.currentPage();   // কোন পৃষ্ঠা পর্যন্ত পড়লেন মনে রাখে
store.save();
}
}
}

@Override
protected void onDestroy() {
super.onDestroy();
cancelWarm.set(true);
if (pdf != null) {
pdf.close();
}
}
}
BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/Shapes.java <<'BOOKSHELF_EOF'
package com.boighor.app;

/**
* আকার (লাইন, তীর, আয়তক্ষেত্র, বৃত্ত, ত্রিভুজ, তারা)।
* প্রতিটি আকার আসলে সাধারণ কলমের দাগ (বিন্দুর সারি) হিসেবে সেভ হয়,
* তাই ইরেজার, পূর্বাবস্থা, সেভ-লোড সব আগের মতোই কাজ করে।
* নতুন আকার যোগ করতে: নিচে একটি নাম দিন, ALL তালিকায় বসান, আর fill()-এর switch-এ একটি case লিখুন।
*/
final class Shapes {
static final int LINE = 0, ARROW = 1, RECT = 2, OVAL = 3, TRIANGLE = 4, STAR = 5;

/** টুলবারে যে ক্রমে আকারগুলো দেখাবে। */
static final int[] ALL = {LINE, ARROW, RECT, OVAL, TRIANGLE, STAR};

private Shapes() {
}

/** (x0,y0) থেকে (x1,y1) টানা বাক্সের ভেতরে আকারটি s-এ বসায় (আগের বিন্দু মুছে)। */
static void fill(Annotations.Stroke s, int shape, float x0, float y0, float x1, float y1) {
s.clear();
float l = Math.min(x0, x1);
float r = Math.max(x0, x1);
float t = Math.min(y0, y1);
float b = Math.max(y0, y1);
float cx = (l + r) / 2f;
float cy = (t + b) / 2f;
float rx = (r - l) / 2f;
float ry = (b - t) / 2f;

switch (shape) {
case LINE:
s.add(x0, y0);
s.add(x1, y1);
break;

case ARROW: {
s.add(x0, y0);
s.add(x1, y1);
float len = (float) Math.hypot(x1 - x0, y1 - y0);
if (len > 0.00001f) {
float ang = (float) Math.atan2(y1 - y0, x1 - x0);
float head = Math.min(0.045f, len * 0.4f);
float a1 = ang + (float) Math.PI * 0.84f;
float a2 = ang - (float) Math.PI * 0.84f;
s.add(x1 + head * (float) Math.cos(a1), y1 + head * (float) Math.sin(a1));
s.add(x1, y1);
s.add(x1 + head * (float) Math.cos(a2), y1 + head * (float) Math.sin(a2));
}
break;
}

case RECT:
s.add(l, t);
s.add(r, t);
s.add(r, b);
s.add(l, b);
s.add(l, t);
break;

case OVAL:
for (int i = 0; i <= 48; i++) {
double a = Math.PI * 2 * i / 48;
s.add(cx + rx * (float) Math.cos(a), cy + ry * (float) Math.sin(a));
}
break;

case TRIANGLE:
s.add(cx, t);
s.add(r, b);
s.add(l, b);
s.add(cx, t);
break;

case STAR:
default:
for (int i = 0; i <= 10; i++) {
double a = -Math.PI / 2 + i * Math.PI / 5;
float k = (i % 2 == 0) ? 1f : 0.42f;
s.add(cx + rx * k * (float) Math.cos(a), cy + ry * k * (float) Math.sin(a));
}
break;
}
}
}
BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/Store.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.content.Context;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.File;
import java.util.ArrayList;
import java.util.Collections;

/**
* বিভাগ, বই আর ট্র্যাশের তালিকা মনে রাখে।
* বইয়ের আসল ফাইল থাকে অ্যাপের নিজস্ব "boighor" ফোল্ডারে,
* হাতে আঁকা দাগ থাকে "boighor_ann" ফোল্ডারে (আসল PDF কখনো বদলায় না),
* আর পৃষ্ঠার মাপের তথ্য (দ্রুত খোলার জন্য) থাকে "boighor_dim" ফোল্ডারে।
*/
final class Store {
static final class Cat {
String id;
String name;
String parent = "";     // যে বিভাগের ভিতরে আছে তার id; ফাঁকা = সবার ওপরের (মূল) বিভাগ
}

/**
* বিভাগের ভিতরের ফোল্ডার: তালিকায় বইয়ের সারির মতোই দেখায়, কিন্তু চাপলে বই না খুলে ভিতরে আরেকটি পাতা খোলে।
* সেই পাতায় বই আর আরও ফোল্ডার রাখা যায়।
*/
static final class Folder {
String id;
String name;
String cat = "";        // যে বিভাগের ভিতরে আছে তার id
String parent = "";     // যে ফোল্ডারের ভিতরে আছে তার id; ফাঁকা = বিভাগের সবার ওপরের পাতা
int ord;                // তালিকায় সাজানোর ক্রম (ছোট সংখ্যা আগে; ফোল্ডার ও বই একসঙ্গে)
}

static final class Book {
String id;
String title;
String file;
String cat = "";        // বিভাগের id (ফোল্ডারে থাকলেও এটা বিভাগেরই id)
String folder = "";     // যে ফোল্ডারের ভিতরে আছে তার id; ফাঁকা = বিভাগের সবার ওপরের পাতা
int ord;                // তালিকায় সাজানোর ক্রম (ছোট সংখ্যা আগে)
int last;               // শেষ কোন পৃষ্ঠা পর্যন্ত পড়া (০ থেকে শুরু)
boolean trashed;        // ট্র্যাশে আছে কিনা
long trashedAt;         // কখন ট্র্যাশে গেছে
String catName = "";    // ট্র্যাশে যাওয়ার সময়ের বিভাগের নাম
}

private static Store inst;

static synchronized Store get(Context c) {
if (inst == null) {
inst = new Store(c);
}
return inst;
}

final ArrayList<Cat> cats = new ArrayList<Cat>();
final ArrayList<Folder> folders = new ArrayList<Folder>();
final ArrayList<Book> books = new ArrayList<Book>();
private final Context ctx;

private Store(Context c) {
ctx = c.getApplicationContext();
load();
}

// ------------------------------------------------------------ ফোল্ডার ও ফাইল

File dir() {
File d = new File(ctx.getFilesDir(), "boighor");
if (!d.exists()) {
d.mkdirs();
}
return d;
}

File annFile(String bookId) {
File d = new File(ctx.getFilesDir(), "boighor_ann");
if (!d.exists()) {
d.mkdirs();
}
return new File(d, bookId + ".ann");
}

/** পৃষ্ঠার মাপের তথ্যের ফাইল (বই দ্রুত খোলার জন্য, PageSizes দেখুন)। */
File sizeFile(String bookId) {
File d = new File(ctx.getFilesDir(), "boighor_dim");
if (!d.exists()) {
d.mkdirs();
}
return new File(d, bookId + ".dim");
}

/** পৃষ্ঠার ছবির স্থায়ী ক্যাশ-ফোল্ডার (বই বন্ধ করে আবার খুললেও সঙ্গে সঙ্গে দেখানোর জন্য, PageCache দেখুন)। */
File pageDir(String bookId) {
File d = new File(new File(ctx.getFilesDir(), "boighor_pg"), bookId);
if (!d.exists()) {
d.mkdirs();
}
return d;
}

static String newId() {
return Long.toString(System.currentTimeMillis(), 36)
+ Integer.toString((int) (Math.random() * 1000), 36);
}

// ------------------------------------------------------------ বিভাগ

Cat addCat(String name) {
return addCat(name, "");
}

/** parentId ফাঁকা হলে মূল বিভাগ; নইলে ওই বিভাগের ভিতরের (নেস্টেড) বিভাগ। */
Cat addCat(String name, String parentId) {
Cat c = new Cat();
c.id = newId();
c.name = name;
c.parent = parentId == null ? "" : parentId;
cats.add(c);
save();
return c;
}

/** একটি বিভাগের সরাসরি ভিতরের বিভাগগুলো (parentId ফাঁকা হলে সব মূল বিভাগ)। */
ArrayList<Cat> children(String parentId) {
ArrayList<Cat> r = new ArrayList<Cat>();
String pid = parentId == null ? "" : parentId;
for (Cat c : cats) {
if (c.parent.equals(pid)) {
r.add(c);
}
}
return r;
}

/** একই স্তরের বিভাগগুলো (নিজেসহ)। */
ArrayList<Cat> siblings(String id) {
Cat c = cat(id);
return children(c == null ? "" : c.parent);
}

/** সবার ওপরের বিভাগ থেকে শুরু করে এই বিভাগ পর্যন্ত পথ। */
ArrayList<Cat> path(String id) {
ArrayList<Cat> r = new ArrayList<Cat>();
Cat c = cat(id);
while (c != null && r.size() < 50) {
r.add(0, c);
c = c.parent.isEmpty() ? null : cat(c.parent);
}
return r;
}

/** “গণিত › বীজগণিত” ধরনের পুরো নাম। */
String fullName(Cat c) {
StringBuilder sb = new StringBuilder();
for (Cat p : path(c.id)) {
if (sb.length() > 0) {
sb.append(" › ");
}
sb.append(p.name);
}
return sb.toString();
}

Cat cat(String id) {
for (Cat c : cats) {
if (c.id.equals(id)) {
return c;
}
}
return null;
}

/** বিভাগ মুছলে তার ভিতরের সব নেস্টেড বিভাগ মুছে যায়, আর সব বই ট্র্যাশে যায়। */
void removeCat(Cat c) {
removeCatTree(c, System.currentTimeMillis());
save();
}

private void removeCatTree(Cat c, long now) {
for (Cat k : children(c.id)) {
removeCatTree(k, now);
}
for (Book b : books) {
if (!b.trashed && b.cat.equals(c.id)) {
b.trashed = true;
b.trashedAt = now;
b.catName = c.name;
}
}
for (int i = folders.size() - 1; i >= 0; i--) {
if (folders.get(i).cat.equals(c.id)) {
folders.remove(i);
}
}
cats.remove(c);
}

/** sibling বিভাগগুলোর ক্রম বদলায়: ids = একই স্তরের বিভাগের id, নতুন ক্রমে (এডিটে টেনে সাজানোর পর)। */
void reorderCats(ArrayList<String> ids) {
ArrayList<Cat> moved = new ArrayList<Cat>();
for (String id : ids) {
Cat c = cat(id);
if (c != null) {
moved.add(c);
}
}
ArrayList<Integer> slots = new ArrayList<Integer>();
for (int i = 0; i < cats.size(); i++) {
if (moved.contains(cats.get(i))) {
slots.add(i);
}
}
if (slots.size() != moved.size()) {
return;
}
for (int i = 0; i < slots.size(); i++) {
cats.set(slots.get(i), moved.get(i));
}
save();
}

// ------------------------------------------------------------ ফোল্ডার

/** catId বিভাগের ভিতরে নতুন ফোল্ডার; parentId ফাঁকা হলে বিভাগের সবার ওপরের পাতায়, নইলে ওই ফোল্ডারের ভিতরে। */
Folder addFolder(String name, String catId, String parentId) {
Folder f = new Folder();
f.id = newId();
f.name = name;
f.cat = catId;
f.parent = parentId == null ? "" : parentId;
f.ord = nextOrd(f.cat, f.parent);
folders.add(f);
save();
return f;
}

Folder folder(String id) {
if (id == null || id.isEmpty()) {
return null;
}
for (Folder f : folders) {
if (f.id.equals(id)) {
return f;
}
}
return null;
}

/** একটি পাতার (বিভাগের সবার ওপরের পাতা বা কোনো ফোল্ডারের) সরাসরি ভিতরের ফোল্ডারগুলো। */
ArrayList<Folder> foldersIn(String catId, String parentId) {
ArrayList<Folder> r = new ArrayList<Folder>();
String pid = parentId == null ? "" : parentId;
for (Folder f : folders) {
if (f.cat.equals(catId) && f.parent.equals(pid)) {
r.add(f);
}
}
return r;
}

/** সবার বাইরের ফোল্ডার থেকে শুরু করে এই ফোল্ডার পর্যন্ত পথ। */
ArrayList<Folder> folderPath(String id) {
ArrayList<Folder> r = new ArrayList<Folder>();
Folder f = folder(id);
while (f != null && r.size() < 50) {
r.add(0, f);
f = folder(f.parent);
}
return r;
}

/** ফোল্ডার মুছলে ভিতরের সব ফোল্ডার মুছে যায়, আর সব বই ট্র্যাশে যায়। */
void removeFolder(Folder f) {
removeFolderTree(f, System.currentTimeMillis());
save();
}

private void removeFolderTree(Folder f, long now) {
for (Folder k : foldersIn(f.cat, f.id)) {
removeFolderTree(k, now);
}
Cat c = cat(f.cat);
for (Book b : books) {
if (!b.trashed && b.folder.equals(f.id)) {
b.trashed = true;
b.trashedAt = now;
b.catName = c != null ? c.name : "";
}
}
folders.remove(f);
}

// ------------------------------------------------------------ পাতার ভিতরের সাজানো

/** একটি পাতার ফোল্ডার ও বই (ট্র্যাশে নেই এমন), সাজানো ক্রমে। উপাদান: Folder বা Book। */
ArrayList<Object> items(String catId, String folderId) {
ArrayList<Object> r = new ArrayList<Object>();
String fid = folderId == null ? "" : folderId;
for (Folder f : folders) {
if (f.cat.equals(catId) && f.parent.equals(fid)) {
r.add(f);
}
}
for (Book b : books) {
if (!b.trashed && b.cat.equals(catId) && b.folder.equals(fid)) {
r.add(b);
}
}
Collections.sort(r, (x, y) -> Integer.compare(ordOf(x), ordOf(y)));
return r;
}

private static int ordOf(Object o) {
return o instanceof Folder ? ((Folder) o).ord : ((Book) o).ord;
}

/** একটি পাতার শেষে বসানোর ক্রম-সংখ্যা। */
private int nextOrd(String catId, String folderId) {
int max = -1;
for (Object o : items(catId, folderId)) {
max = Math.max(max, ordOf(o));
}
return max + 1;
}

/** list-এর ক্রমটাই নতুন ক্রম হিসেবে সেভ করে (এডিটে টেনে সাজানোর পর)। */
void setOrder(ArrayList<Object> list) {
for (int i = 0; i < list.size(); i++) {
Object o = list.get(i);
if (o instanceof Folder) {
((Folder) o).ord = i;
} else {
((Book) o).ord = i;
}
}
save();
}

// ------------------------------------------------------------ ক্রমানুসারে সাজানো (সেটিংসের এডিটে চেপে ধরলে)

/** সাজানোর ধরন: অক্ষর অনুযায়ী (নামের প্রথম শব্দ দিয়ে)। */
static final int SORT_LETTERS = 0;
/** সাজানোর ধরন: সংখ্যা অনুযায়ী (নামের প্রথম দুটি সংখ্যা দিয়ে)। */
static final int SORT_NUMBERS = 1;

private static final java.text.Collator COLL = java.text.Collator.getInstance();

static {
COLL.setStrength(java.text.Collator.SECONDARY);   // বড়-ছোট হাতের অক্ষর সমান ধরা হয়
}

/** একটি পাতার (বিভাগ বা ফোল্ডারের) ফোল্ডার ও বই ছোট থেকে বড় ক্রমে সাজিয়ে সেভ করে। */
void sortPage(String catId, String folderId, int mode) {
ArrayList<Object> list = items(catId, folderId);
Collections.sort(list, (x, y) -> compareNames(nameOf(x), nameOf(y), mode));
setOrder(list);
}

/** একই স্তরের বিভাগগুলোর ক্রম ছোট থেকে বড় সাজিয়ে সেভ করে (parentId ফাঁকা = মূল বিভাগ)। */
void sortCats(String parentId, int mode) {
ArrayList<Cat> list = children(parentId);
Collections.sort(list, (x, y) -> compareNames(x.name, y.name, mode));
ArrayList<String> ids = new ArrayList<String>();
for (Cat c : list) {
ids.add(c.id);
}
reorderCats(ids);
}

private static String nameOf(Object o) {
return o instanceof Folder ? ((Folder) o).name : ((Book) o).title;
}

private static int compareNames(String a, String b, int mode) {
if (mode == SORT_NUMBERS) {
long[] x = firstNumbers(a);
long[] y = firstNumbers(b);
boolean hx = x[0] >= 0;
boolean hy = y[0] >= 0;
if (hx != hy) {
return hx ? -1 : 1;   // সংখ্যা নেই এমন নাম সবার শেষে
}
if (hx) {
int c = Long.compare(x[0], y[0]);
if (c == 0) {
c = Long.compare(x[1], y[1]);
}
if (c != 0) {
return c;
}
}
} else {
// অক্ষর + সংখ্যা একসঙ্গে: প্রথম শব্দ অক্ষর অনুযায়ী, তার ভিতরের সংখ্যা সংখ্যার মান অনুযায়ী (Book 2, Book 10)
int c = naturalCompare(firstWord(a), firstWord(b));
if (c != 0) {
return c;
}
long[] x = firstNumbers(a);
long[] y = firstNumbers(b);
boolean hx = x[0] >= 0;
boolean hy = y[0] >= 0;
if (hx != hy) {
return hx ? -1 : 1;
}
if (hx) {
c = Long.compare(x[0], y[0]);
if (c == 0) {
c = Long.compare(x[1], y[1]);
}
if (c != 0) {
return c;
}
}
}
return COLL.compare(a, b);
}

private static int digitOf(char ch) {
if (ch >= '0' && ch <= '9') {
return ch - '0';
}
if (ch >= '\u09E6' && ch <= '\u09EF') {
return ch - '\u09E6';
}
return -1;
}

/** অক্ষরের অংশ Collator দিয়ে, সংখ্যার অংশ মান দিয়ে তুলনা (A2 < A10)। */
private static int naturalCompare(String a, String b) {
int i = 0;
int j = 0;
while (i < a.length() && j < b.length()) {
boolean da = digitOf(a.charAt(i)) >= 0;
boolean db = digitOf(b.charAt(j)) >= 0;
if (da && db) {
long x = 0;
long y = 0;
int n = 0;
while (i < a.length() && digitOf(a.charAt(i)) >= 0) {
if (n++ < 15) {
x = x * 10 + digitOf(a.charAt(i));
}
i++;
}
n = 0;
while (j < b.length() && digitOf(b.charAt(j)) >= 0) {
if (n++ < 15) {
y = y * 10 + digitOf(b.charAt(j));
}
j++;
}
if (x != y) {
return Long.compare(x, y);
}
} else if (da != db) {
return da ? -1 : 1;   // সংখ্যা অক্ষরের আগে
} else {
int si = i;
int sj = j;
while (i < a.length() && digitOf(a.charAt(i)) < 0) {
i++;
}
while (j < b.length() && digitOf(b.charAt(j)) < 0) {
j++;
}
int c = COLL.compare(a.substring(si, i), b.substring(sj, j));
if (c != 0) {
return c;
}
}
}
return Integer.compare(a.length() - i, b.length() - j);
}

/** নামের প্রথম শব্দ (শুরুর চিহ্ন বাদ দিয়ে, প্রথম ফাঁক পর্যন্ত)। */
private static String firstWord(String name) {
int i = 0;
while (i < name.length() && !Character.isLetterOrDigit(name.charAt(i))) {
i++;
}
int j = i;
while (j < name.length() && !Character.isWhitespace(name.charAt(j))) {
j++;
}
return name.substring(i, j);
}

/** নামের প্রথম দুটি সংখ্যা (ইংরেজি বা বাংলা অঙ্কে)। না থাকলে −১। */
private static long[] firstNumbers(String name) {
long[] r = new long[]{-1, -1};
int found = 0;
long cur = 0;
int digits = 0;
for (int i = 0; i <= name.length() && found < 2; i++) {
int d = -1;
if (i < name.length()) {
char ch = name.charAt(i);
if (ch >= '0' && ch <= '9') {
d = ch - '0';
} else if (ch >= '\u09E6' && ch <= '\u09EF') {
d = ch - '\u09E6';
}
}
if (d >= 0) {
if (digits < 15) {
cur = cur * 10 + d;
}
digits++;
} else if (digits > 0) {
r[found++] = cur;
cur = 0;
digits = 0;
}
}
return r;
}

/** বইগুলো অন্য বিভাগে বা ফোল্ডারে নেয় (folderId ফাঁকা = বিভাগের সবার ওপরের পাতা); সেখানে সবার শেষে বসে। */
void moveBooks(ArrayList<Book> list, String catId, String folderId) {
String fid = folderId == null ? "" : folderId;
for (Book b : list) {
if (b.cat.equals(catId) && b.folder.equals(fid)) {
continue;
}
b.cat = catId;
b.folder = fid;
b.ord = nextOrd(catId, fid);
}
save();
}

/** একসঙ্গে অনেক বই ট্র্যাশে পাঠায়। */
void trashAll(ArrayList<Book> list) {
long now = System.currentTimeMillis();
for (Book b : list) {
Cat c = cat(b.cat);
b.trashed = true;
b.trashedAt = now;
b.catName = c != null ? c.name : "";
}
save();
}

/** নতুন যোগ হওয়া বইগুলো তালিকায় বসায়; নিজের পাতার সবার শেষে থাকে। */
void addImported(ArrayList<Book> list) {
for (Book b : list) {
b.ord = nextOrd(b.cat, b.folder);
books.add(b);
}
save();
}

// ------------------------------------------------------------ বই

/** নতুন বই তৈরি করে (এখনো তালিকায় যোগ হয়নি)। */
Book newBook(String title, String cat) {
return newBook(title, cat, "");
}

/** folder ফাঁকা হলে বই বিভাগের সবার ওপরের পাতায় যায়, নইলে ওই ফোল্ডারে। */
Book newBook(String title, String cat, String folder) {
Book b = new Book();
b.id = newId();
b.title = title;
b.cat = cat == null ? "" : cat;
b.folder = folder == null ? "" : folder;
b.file = new File(dir(), b.id + ".pdf").getAbsolutePath();
return b;
}

Book book(String id) {
for (Book b : books) {
if (b.id.equals(id)) {
return b;
}
}
return null;
}

/** একটি বিভাগের (ট্র্যাশে নেই এমন) বইগুলো। */
ArrayList<Book> inCat(String catId) {
ArrayList<Book> r = new ArrayList<Book>();
for (Book b : books) {
if (!b.trashed && b.cat.equals(catId)) {
r.add(b);
}
}
return r;
}

// ------------------------------------------------------------ ট্র্যাশ

void trash(Book b) {
Cat c = cat(b.cat);
b.trashed = true;
b.trashedAt = System.currentTimeMillis();
b.catName = c != null ? c.name : "";
save();
}

/** বিভাগ ছাড়া বইয়ের জন্য ডিফল্ট বিভাগের নাম (ভাষা অনুযায়ী)। আগের তৈরি “অন্যান্য” বিভাগও চেনা যায়। */
private static String otherName() {
return Lang.t("Others", "অন্যান্য");
}

/** ট্র্যাশ থেকে ফেরায়। বিভাগটি আর না থাকলে একই নামে আবার বানায়। */
void restore(Book b) {
if (cat(b.cat) == null) {
Cat c = new Cat();
c.id = (b.cat == null || b.cat.isEmpty()) ? newId() : b.cat;
c.name = b.catName.isEmpty() ? otherName() : b.catName;
cats.add(c);
b.cat = c.id;
}
if (!b.folder.isEmpty()) {
Folder f = folder(b.folder);
if (f == null || !f.cat.equals(b.cat)) {
b.folder = "";   // ফোল্ডারটি আর নেই: বই বিভাগের সবার ওপরের পাতায় ফেরে
}
}
b.trashed = false;
save();
}

/** চিরতরে মুছে ফেলে: PDF ফাইল, দাগের ফাইল ও মাপের ফাইল তিনটিই যায়। */
private final java.util.HashSet<String> held = new java.util.HashSet<String>();

/** তালিকা থেকে সরায়, কিন্তু Undo-র সময় পর্যন্ত ফাইল রেখে দেয়। */
void hide(ArrayList<Book> list) {
for (Book b : list) {
held.add(b.file);
books.remove(b);
}
save();
}

void unhide(ArrayList<Book> list) {
for (Book b : list) {
held.remove(b.file);
books.add(b);
}
save();
}

void purge(ArrayList<Book> list) {
for (Book b : list) {
held.remove(b.file);
deleteForever(b);
}
}

/** বইগুলোর এখনকার জায়গা মনে রাখে; ফেরত পাওয়া Runnable সেখানে ফিরিয়ে দেয়। */
Runnable places(ArrayList<Book> list) {
final ArrayList<Runnable> back = new ArrayList<Runnable>();
for (final Book b : list) {
final String cat = b.cat;
final String folder = b.folder;
final int ord = b.ord;
back.add(() -> {
b.cat = cat;
b.folder = folder;
b.ord = ord;
});
}
return () -> {
for (Runnable r : back) {
r.run();
}
save();
};
}

void deleteForever(Book b) {
new File(b.file).delete();
PageCache.clear(pageDir(b.id));
annFile(b.id).delete();
sizeFile(b.id).delete();
books.remove(b);
save();
}

void emptyTrash() {
ArrayList<Book> t = trashList();
for (Book b : t) {
new File(b.file).delete();
PageCache.clear(pageDir(b.id));
annFile(b.id).delete();
sizeFile(b.id).delete();
books.remove(b);
}
save();
}

ArrayList<Book> trashList() {
ArrayList<Book> r = new ArrayList<Book>();
for (Book b : books) {
if (b.trashed) {
r.add(b);
}
}
Collections.sort(r, (x, y) -> Long.compare(y.trashedAt, x.trashedAt));
return r;
}

long trashBytes() {
long n = 0;
for (Book b : books) {
if (b.trashed) {
n += new File(b.file).length();
}
}
return n;
}

/** তালিকায় নেই এমন অর্ধেক কপি হওয়া ফাইল মুছে ফেলে। */
void cleanup() {
File[] files = dir().listFiles();
if (files == null) {
return;
}
for (File f : files) {
boolean used = false;
for (Book b : books) {
if (b.file.equals(f.getAbsolutePath())) {
used = true;
}
}
if (!used && !held.contains(f.getAbsolutePath())) {
f.delete();
}
}
}

// ------------------------------------------------------------ সংরক্ষণ

private void load() {
parse(ctx.getSharedPreferences("boighor_data", Context.MODE_PRIVATE).getString("json", "{}"));
}

/** সেভ করা লেখা থেকে বিভাগ, ফোল্ডার আর বই পড়ে তালিকায় বসায়। */
private void parse(String raw) {
cats.clear();
folders.clear();
books.clear();
try {
JSONObject root = new JSONObject(raw);
JSONArray ca = root.optJSONArray("cats");
if (ca != null) {
for (int i = 0; i < ca.length(); i++) {
JSONObject o = ca.getJSONObject(i);
Cat c = new Cat();
c.id = o.getString("id");
c.name = o.getString("name");
c.parent = o.optString("p", "");
cats.add(c);
}
}
JSONArray fa = root.optJSONArray("folders");
if (fa != null) {
for (int i = 0; i < fa.length(); i++) {
JSONObject o = fa.getJSONObject(i);
Folder f = new Folder();
f.id = o.getString("id");
f.name = o.getString("name");
f.cat = o.optString("c", "");
f.parent = o.optString("p", "");
f.ord = o.optInt("o", 0);
folders.add(f);
}
}
JSONArray ba = root.optJSONArray("books");
if (ba != null) {
for (int i = 0; i < ba.length(); i++) {
JSONObject o = ba.getJSONObject(i);
Book b = new Book();
b.id = o.getString("id");
b.title = o.getString("t");
b.file = o.getString("f");
b.cat = o.optString("c", "");
b.folder = o.optString("fo", "");
b.ord = o.optInt("o", 0);
b.last = o.optInt("l", 0);
b.trashed = o.optBoolean("tr", false);
b.trashedAt = o.optLong("ta", 0);
b.catName = o.optString("cn", "");
books.add(b);
}
}
} catch (Exception e) {
// সেভ করা তথ্য নষ্ট হলে ফাঁকা থেকে শুরু
}
migrate();
}

/** আগের ভার্সনের "বিভাগ ছাড়া" বইগুলোকে "অন্যান্য" বিভাগে রাখে, যাতে হারিয়ে না যায়। */
private void migrate() {
Cat other = null;
boolean changed = false;
// বাইরের বিভাগটি না থাকলে ওই বিভাগ মূল বিভাগ হয়ে যায়, যাতে হারিয়ে না যায়
for (Cat c : cats) {
if (!c.parent.isEmpty() && (cat(c.parent) == null || c.parent.equals(c.id))) {
c.parent = "";
changed = true;
}
}
// যে বিভাগের ভিতরে ছিল সেটি না থাকলে ফোল্ডারও যায়; বাইরের ফোল্ডার না থাকলে বিভাগের সবার ওপরের পাতায় আসে
for (int i = folders.size() - 1; i >= 0; i--) {
if (cat(folders.get(i).cat) == null) {
folders.remove(i);
changed = true;
}
}
for (Folder f : folders) {
if (!f.parent.isEmpty() && (folder(f.parent) == null || f.parent.equals(f.id))) {
f.parent = "";
changed = true;
}
}
for (Book b : books) {
if (!b.folder.isEmpty() && folder(b.folder) == null) {
b.folder = "";
changed = true;
}
}
for (Book b : books) {
if (b.trashed) {
continue;
}
if (b.cat == null || b.cat.isEmpty() || cat(b.cat) == null) {
if (other == null) {
for (Cat c : cats) {
if (c.name.equals("অন্যান্য") || c.name.equals("Others")) {
other = c;
}
}
if (other == null) {
other = new Cat();
other.id = newId();
other.name = otherName();
cats.add(other);
}
}
b.cat = other.id;
changed = true;
}
}
if (changed) {
save();
}
}

/** পুরো তালিকাকে একটি লেখায় বদলায় (সেভ আর এডিটের কপির জন্য)। ভুল হলে null। */
private String toJson() {
try {
JSONArray ca = new JSONArray();
for (Cat c : cats) {
JSONObject o = new JSONObject();
o.put("id", c.id);
o.put("name", c.name);
o.put("p", c.parent);
ca.put(o);
}
JSONArray fa = new JSONArray();
for (Folder f : folders) {
JSONObject o = new JSONObject();
o.put("id", f.id);
o.put("name", f.name);
o.put("c", f.cat);
o.put("p", f.parent);
o.put("o", f.ord);
fa.put(o);
}
JSONArray ba = new JSONArray();
for (Book b : books) {
JSONObject o = new JSONObject();
o.put("id", b.id);
o.put("t", b.title);
o.put("f", b.file);
o.put("c", b.cat);
o.put("fo", b.folder);
o.put("o", b.ord);
o.put("l", b.last);
o.put("tr", b.trashed);
o.put("ta", b.trashedAt);
o.put("cn", b.catName);
ba.put(o);
}
JSONObject root = new JSONObject();
root.put("cats", ca);
root.put("folders", fa);
root.put("books", ba);
return root.toString();
} catch (Exception e) {
return null;
}
}

synchronized void save() {
String json = toJson();
if (json == null) {
return;
}
ctx.getSharedPreferences("boighor_data", Context.MODE_PRIVATE)
.edit().putString("json", json).apply();
}

/** এডিট শুরুর সময়ের অবস্থার কপি (✕ চাপলে এতে ফেরা যায়)। */
synchronized String snapshot() {
String json = toJson();
return json == null ? "" : json;
}

/** snapshot()-এর কপিতে ফেরে (বই, ফোল্ডার, বিভাগ ও তাদের ক্রম আগের মতো হয়ে যায়)। */
synchronized void restoreSnapshot(String raw) {
if (raw == null || raw.isEmpty()) {
return;
}
parse(raw);
save();
}
}

BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/Dup.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.app.Activity;
import java.util.ArrayList;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;

/** ইমপোর্টে একই নামের বই পেলে অনুমতি নেয়: বাদ, নাকি রিপ্লেস। */
final class Dup {
    private final Activity act;
    private final Store store;
    private final Ui.Prog pd;
    static final int SKIP = 0, REPLACE = 1, BOTH = 2;
    private volatile Integer all;
    private final ArrayList<Store.Book[]> swaps = new ArrayList<Store.Book[]>();

    Dup(Activity a, Store s, Ui.Prog p) {
        act = a;
        store = s;
        pd = p;
    }

    /** SKIP, REPLACE বা BOTH। শুধু পেছনের থ্রেড থেকে ডাকতে হবে। */
    int ask(final String title) {
        final long asked = android.os.SystemClock.elapsedRealtime();
        if (all != null) {
            pd.spoiled |= all == SKIP;
            return all;
        }
        final CountDownLatch l = new CountDownLatch(1);
        final int[] pick = {SKIP};
        act.runOnUiThread(() -> Jobs.whenVisible(a -> Ui.askDuplicate(a, Palette.load(a), title, (r, forAll) -> {
            pick[0] = r;
            if (forAll) {
                all = r;
            }
            l.countDown();
        })));
        try {
            while (!l.await(300, TimeUnit.MILLISECONDS)) {
                if (pd.cancel.get()) {
                    return SKIP;
                }
            }
        } catch (InterruptedException e) {
            return SKIP;
        }
        pd.idle += android.os.SystemClock.elapsedRealtime() - asked;
        pd.spoiled |= pick[0] == SKIP;
        return pick[0];
    }

    void swap(Store.Book old, Store.Book fresh) {
        swaps.add(new Store.Book[]{old, fresh});
    }

    /** ইমপোর্ট সফল হলে তবেই পুরোনো বই ট্র্যাশে যায় (UI থ্রেডে)। */
    void finish() {
        for (Store.Book[] p : swaps) {
            p[1].ord = p[0].ord;
            store.trash(p[0]);
        }
        store.save();
    }
}
BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/ReadMode.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.app.Activity;
import android.content.Context;
import android.graphics.ColorMatrix;
import android.graphics.ColorMatrixColorFilter;
import android.graphics.Paint;
import android.view.View;
import android.view.Window;

/** রিডিং মোড: নীল আলো কমিয়ে পর্দায় উষ্ণ রং (লাল ১০০%, সবুজ ৮৯%, নীল ৭২%)। */
final class ReadMode {
    static boolean on(Context c) {
        return c.getSharedPreferences("boighor_ui", Context.MODE_PRIVATE).getBoolean("reading", false);
    }

    static void set(Context c, boolean v) {
        c.getSharedPreferences("boighor_ui", Context.MODE_PRIVATE).edit().putBoolean("reading", v).apply();
    }

    static void apply(Activity a) {
        apply(a, a.getWindow());
    }

    static void apply(Context c, Window w) {
        if (w == null) {
            return;
        }
        if (!on(c)) {
            w.getDecorView().setLayerType(View.LAYER_TYPE_NONE, null);
            return;
        }
        ColorMatrix m = new ColorMatrix();
        m.setScale(1f, 0.89f, 0.72f, 1f);
        Paint p = new Paint();
        p.setColorFilter(new ColorMatrixColorFilter(m));
        w.getDecorView().setLayerType(View.LAYER_TYPE_HARDWARE, p);
    }
}
BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/ViewMenu.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.app.Activity;
     import android.content.SharedPreferences;
import android.content.pm.ActivityInfo;
import android.graphics.drawable.GradientDrawable;
import android.view.Gravity;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewConfiguration;
     import android.widget.FrameLayout;
import android.widget.LinearLayout;

/** পড়ার পাতার ভাসমান গোল বাটন আর দেখার ধরনের অপশন। */
final class ViewMenu {
    static final int ZIP_ICON = -7;

    static View zipIcon(Activity a, int color) {
        byte[] png = android.util.Base64.decode(Icons.ZIP, android.util.Base64.DEFAULT);
        android.widget.ImageView v = new android.widget.ImageView(a);
        v.setImageBitmap(android.graphics.BitmapFactory.decodeByteArray(png, 0, png.length));
        v.setColorFilter(color);   // থিমের রঙে, গাঢ় থিমেও দেখা যাবে
        return v;
    }

    static void attach(final Activity a, final Palette p, final FrameLayout root, final PdfView pdf) {
        final int size = Palette.dp(a, 48);
        final int hide = size / 3;
        final SharedPreferences sp = a.getSharedPreferences("boighor_ui", 0);
        final FrameLayout b = new FrameLayout(a);
        b.addView(new IconView(a, IconView.BOOK, p.text), new FrameLayout.LayoutParams(size / 2, size / 2, Gravity.CENTER));
        b.setBackground(round(a, p, size / 2));
        final LinearLayout bar = new LinearLayout(a);
        bar.setBackground(round(a, p, size / 2));
        bar.setElevation(Palette.dp(a, 4));
        bar.setVisibility(View.GONE);
        root.addView(bar, new FrameLayout.LayoutParams(0, size));
        root.addView(b, new FrameLayout.LayoutParams(size, size));

        // tucked = এক-তৃতীয়াংশ পর্দার বাইরে, আবছা; নইলে পুরোটা বেরিয়ে ধারে লেগে থাকে
        final java.util.function.BiConsumer<Boolean, Integer> go = (tucked, ms) -> {
            float[] box = bounds(root, pdf, size);
            int edge = sp.getInt("fab_edge", 1);
            float at = sp.getFloat("fab_at", 0.75f);
            float x = edge == 0 ? box[0] : edge == 1 ? box[2] : box[0] + at * (box[2] - box[0]);
            float y = edge == 2 ? box[1] : edge == 3 ? box[3] : box[1] + at * (box[3] - box[1]);
            if (tucked) {
                x += edge == 0 ? -hide : edge == 1 ? hide : 0;
                y += edge == 2 ? -hide : edge == 3 ? hide : 0;
            }
            b.setElevation(tucked ? 0 : Palette.dp(a, 5));
            b.animate().x(x).y(y).alpha(tucked ? 0.3f : 1f).setDuration(ms).start();
            if (android.os.Build.VERSION.SDK_INT >= 29) {   // ধারের "ব্যাক" ইশারার সাথে সংঘাত এড়াতে
                b.setSystemGestureExclusionRects(java.util.Collections.singletonList(
                        new android.graphics.Rect(0, 0, size, size)));
            }
        };
        final Runnable rest = () -> {
            if (bar.getVisibility() == View.VISIBLE) {
                close(bar);
            }
            go.accept(true, 250);
        };
        root.addOnLayoutChangeListener((v, l, t, r, bt, ol, ot, or, ob) -> {
            if (r - l != or - ol || bt - t != ob - ot) {
                bar.setVisibility(View.GONE);
                v.post(() -> go.accept(true, 0));
            }
        });
        root.post(() -> go.accept(true, 0));

        final float[] d = new float[4];
        final boolean[] moved = {false};
        final int slop = ViewConfiguration.get(a).getScaledTouchSlop();
        b.setOnTouchListener((v, e) -> {
            int act = e.getActionMasked();
            if (act == MotionEvent.ACTION_DOWN) {
                b.removeCallbacks(rest);
                d[0] = e.getRawX();
                d[1] = e.getRawY();
                d[2] = v.getX();
                d[3] = v.getY();
                moved[0] = false;
                go.accept(false, 150);
            } else if (act == MotionEvent.ACTION_MOVE) {
                float dx = e.getRawX() - d[0];
                float dy = e.getRawY() - d[1];
                moved[0] |= Math.hypot(dx, dy) > slop;
                if (moved[0]) {
                    bar.setVisibility(View.GONE);
                    v.animate().cancel();
                    v.setAlpha(1f);
                    v.setX(d[2] + dx);
                    v.setY(d[3] + dy);
                }
            } else if (act == MotionEvent.ACTION_UP || act == MotionEvent.ACTION_CANCEL) {
                if (moved[0]) {
                    float[] box = bounds(root, pdf, size);
                    float near = Palette.dp(a, 70);
                    // ওপর/নিচের কাছে ছাড়লে সেখানেই; মাঝখানে ছাড়লে বাঁ বা ডান ধারে
                    int edge = v.getY() - box[1] < near ? 2 : box[3] - v.getY() < near ? 3
                            : v.getX() + size / 2f < root.getWidth() / 2f ? 0 : 1;
                    float at = edge < 2 ? (v.getY() - box[1]) / Math.max(1f, box[3] - box[1])
                            : (v.getX() - box[0]) / Math.max(1f, box[2] - box[0]);
                    sp.edit().putInt("fab_edge", edge).putFloat("fab_at", Math.max(0f, Math.min(1f, at))).apply();
                    go.accept(false, 220);
                    b.postDelayed(rest, 1500);
                } else if (act == MotionEvent.ACTION_UP && bar.getVisibility() != View.VISIBLE) {
                    open(a, p, root, pdf, b, bar, size, rest);
                    b.postDelayed(rest, 4000);
                } else {
                    rest.run();
                }
            }
            return true;
        });
    }

    /** বাটন যেটুকু জায়গায় থাকতে পারে: {বাঁ, ওপর, ডান, নিচ}। */
    private static float[] bounds(View root, View pdf, int size) {
        int[] r = new int[2];
        int[] q = new int[2];
        root.getLocationInWindow(r);
        pdf.getLocationInWindow(q);
        return new float[]{root.getPaddingLeft(), q[1] - r[1],
                root.getWidth() - root.getPaddingRight() - size,
                root.getHeight() - root.getPaddingBottom() - size};
    }

    private static GradientDrawable round(Activity a, Palette p, int radius) {
        GradientDrawable g = new GradientDrawable();
        g.setCornerRadius(radius);
        g.setColor(p.card);
        g.setStroke(Palette.dp(a, 1), p.line);
        return g;
    }

    private static void close(final View bar) {
        bar.animate().scaleX(0f).alpha(0f).setDuration(180)
                .withEndAction(() -> bar.setVisibility(View.GONE)).start();
    }

    /** বাটন থেকে দুই আইকনের ছোট বার বের হয়। */
    private static void open(final Activity a, Palette p, FrameLayout root, final PdfView pdf,
                             View b, LinearLayout bar, int size, final Runnable rest) {
        bar.removeAllViews();
        final boolean land = a.getResources().getConfiguration().orientation == 2;
        item(a, p, bar, size, land ? Icons.ROTATE_BACK : Icons.ROTATE, () -> {
            rest.run();
            a.setRequestedOrientation(land ? ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
                    : ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE);
        });
        final boolean single = pdf.mode() == PdfView.SINGLE;
        item(a, p, bar, size, single ? Icons.SCROLL_ICON : Icons.PAGE_ICON, () -> {
            rest.run();
            pdf.setMode(single ? PdfView.SCROLL : PdfView.SINGLE);
        });
        int width = size * 2 + Palette.dp(a, 12);
        int pad = Palette.dp(a, 6);
        bar.setPadding(pad, 0, pad, 0);
        bar.setLayoutParams(new FrameLayout.LayoutParams(width, size));
        float[] box = bounds(root, pdf, size);
        float x = Math.max(box[0], Math.min(box[2], b.getX()));
        float y = Math.max(box[1], Math.min(box[3], b.getY()));
        // বাটন তখনও বেরোচ্ছে, তাই বেরিয়ে আসার পরের জায়গা ধরে হিসাব
        boolean fromRight = x + size / 2f > root.getWidth() / 2f;
        bar.setX(fromRight ? x - width - pad : x + size + pad);
        bar.setY(y);
        bar.setPivotX(fromRight ? width : 0);
        bar.setScaleX(0f);
        bar.setAlpha(0f);
        bar.setVisibility(View.VISIBLE);
        bar.animate().withEndAction(null).scaleX(1f).alpha(1f).setDuration(240)
                .setInterpolator(new android.view.animation.DecelerateInterpolator()).start();
    }

    private static void item(Activity a, Palette p, LinearLayout bar, int size, String data, final Runnable run) {
        android.widget.ImageView icon = image(a, data, p.text);
        int pad = Palette.dp(a, 11);
        icon.setPadding(pad, pad, pad, pad);
        icon.setOnClickListener(v -> run.run());
        bar.addView(icon, new LinearLayout.LayoutParams(size, size));
    }

    private static android.widget.ImageView image(Activity a, String data, int color) {
        byte[] png = android.util.Base64.decode(data, android.util.Base64.DEFAULT);
        android.widget.ImageView v = new android.widget.ImageView(a);
        v.setImageBitmap(android.graphics.BitmapFactory.decodeByteArray(png, 0, png.length));
        v.setColorFilter(color);
        return v;
    }
}
BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/Ui.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.animation.Animator;
import android.animation.AnimatorListenerAdapter;
import android.animation.ValueAnimator;
import android.app.Activity;
import android.app.Dialog;
import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.RectF;
import android.graphics.Typeface;
import android.graphics.drawable.ColorDrawable;
import android.graphics.drawable.GradientDrawable;
import android.text.TextUtils;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.Window;
import android.view.WindowManager;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import java.util.function.Consumer;

/**
* ফোনের ডিফল্ট Toast / AlertDialog / ProgressDialog-এর বদলে নিজের বানানো সাদা-কালো ধাঁচের বাক্স।
*   - গাঢ় থিমে: কালো-সাদা।   - হালকা থিমে: স্বাভাবিক রং (Palette-এর রং)।
*   - শুধু মোছার (Delete) অপশন লাল।
* সব রং Palette থেকে আসে, লালটা নিচের RED থেকে।
*
* সূচি:  ১) রং ও ফন্ট (বদলান এখানে)   ২) ছোট বার্তা (toast)   ৩) বাক্সের কাঠামো
*        ৪) নিশ্চিতকরণ   ৫) লেখা নেওয়া   ৬) তালিকা থেকে বাছাই   ৭) অগ্রগতি বাক্স
*/
final class Ui {
private static final int MATCH = ViewGroup.LayoutParams.MATCH_PARENT;
private static final int WRAP = ViewGroup.LayoutParams.WRAP_CONTENT;

// =====================================================================
// ১) রং ও ফন্ট — নিজের পছন্দমতো বদলান
// =====================================================================

/** বার্তার ধরন (শুধু আইকন আলাদা): OK = সফল, INFO = তথ্য, WARN = সতর্কতা। */
static final int OK = 0, INFO = 1, WARN = 2, PLAIN = 3;   // PLAIN = আইকন ছাড়া শুধু লেখা

/** মোছার অপশনের লাল রং (একমাত্র রঙিন জিনিস)। */
static final int RED = 0xFFE5322D;

// ফন্ট: ফোনের ভেতরের ফন্ট-পরিবার। চাইলে "sans-serif-black", "serif" ইত্যাদি বসাতে পারেন।
private static final String FONT_TITLE = "sans-serif-medium";   // শিরোনাম ও বোতাম
private static final String FONT_BODY = "sans-serif";           // সাধারণ লেখা

private Ui() {
}

private static int dp(Context c, int v) {
return Palette.dp(c, v);
}

/** মূল বোতামের রং: গাঢ় থিমে সাদা, হালকা থিমে অ্যাপের স্বাভাবিক সবুজ। */
private static int mainFill(Palette p) {
return p.dark ? p.text : p.accent;
}

/** মূল বোতামের লেখার রং। */
private static int mainText(Palette p) {
return p.dark ? p.bg : p.onAccent;
}

/** ফন্টসহ লেখা। strong = true হলে শিরোনামের মোটা ফন্ট। */
private static TextView txt(Context c, String s, int sp, int color, boolean strong) {
TextView t = Palette.tv(c, s, sp, color, false);
t.setTypeface(Typeface.create(strong ? FONT_TITLE : FONT_BODY, Typeface.NORMAL));   // মাঝারি ওজন, বোল্ড নয়
return t;
}

private static GradientDrawable fill(int color, float radiusPx) {
GradientDrawable d = new GradientDrawable();
d.setColor(color);
d.setCornerRadius(radiusPx);
return d;
}

// =====================================================================
// ২) নিচে ভেসে ওঠা ছোট বার্তা (গাঢ় থিমে সাদা পট্টি, হালকা থিমে কালো পট্টি)
// =====================================================================

private static Runnable pendingUndo;

/** পরের একটি choose() বাক্সের জন্য: সারির লেখা এক লাইনে / তীর চিহ্ন ছাড়া। */
static boolean oneLine;
static boolean noArrow;
/** পরের একটি choose() বাক্সের শুধু এই সারিতে তীর চিহ্ন থাকবে না (−১ হলে সব সারিতে থাকবে)। */
static int noArrowAt = -1;
/** পরের একটি choose() বাক্স বাইরে চাপলে বা ব্যাক-এ বন্ধ হবে না। */
static boolean sticky;

/** লেখাটি এক লাইনে রাখে; না ধরলে অক্ষর একটু ছোট করে। */
static void fitOneLine(final TextView t, float maxSp, final float minSp) {
    t.setSingleLine(true);
    t.setEllipsize(android.text.TextUtils.TruncateAt.MIDDLE);
    t.setTextSize(maxSp);
    t.addOnLayoutChangeListener((v, l, top, r, b, ol, ot, or, ob) -> {
        int room = r - l - t.getPaddingLeft() - t.getPaddingRight();
        if (room <= 0) {
            return;
        }
        float min = minSp * t.getResources().getDisplayMetrics().scaledDensity;
        android.text.TextPaint paint = new android.text.TextPaint(t.getPaint());
        float size = t.getTextSize();
        while (size > min && paint.measureText(t.getText().toString()) > room) {
            size -= 1f;
            paint.setTextSize(size);
        }
        if (size < t.getTextSize()) {
            final float use = size;
            t.post(() -> t.setTextSize(android.util.TypedValue.COMPLEX_UNIT_PX, use));
        }
    });
}

/** বার্তার নিচে "Undo"। সময় পেরোলে (বা নতুন Undo বার্তা এলে) expire একবার চলে। */
static void undoToast(Activity a, Palette p, String msg, Runnable undo, Runnable expire) {
if (pendingUndo != null) {
pendingUndo.run();
}
final FrameLayout host = a.findViewById(android.R.id.content);
// দুটি আলাদা বার্তা: ওপরে "হয়ে গেছে" (দ্রুত মিলিয়ে যায়), নিচে Undo (আগের মতোই ৬ সেকেন্ড)
final LinearLayout t = new LinearLayout(a);
t.setOrientation(LinearLayout.VERTICAL);
t.setGravity(Gravity.CENTER_HORIZONTAL);
final LinearLayout done = new LinearLayout(a);
done.setGravity(Gravity.CENTER_VERTICAL);
done.setPadding(dp(a, 12), dp(a, 8), dp(a, 18), dp(a, 8));
done.setBackground(fill(p.text, dp(a, 26)));
done.setElevation(dp(a, 8));
TextView m = txt(a, msg, 14, p.bg, false);
m.setPadding(dp(a, 6), dp(a, 4), 0, dp(a, 4));
done.addView(m, new LinearLayout.LayoutParams(WRAP, WRAP));
t.addView(done, new LinearLayout.LayoutParams(WRAP, WRAP));
TextView u = txt(a, Lang.t("By mistake? Undo", "ভুলে হয়েছে? Undo"), 15, p.bg, false);
u.setPadding(dp(a, 20), dp(a, 12), dp(a, 20), dp(a, 12));
u.setBackground(fill(p.text, dp(a, 22)));
u.setElevation(dp(a, 8));
LinearLayout.LayoutParams ul = new LinearLayout.LayoutParams(WRAP, WRAP);
ul.topMargin = dp(a, 10);
t.addView(u, ul);
done.postDelayed(() -> done.animate().alpha(0f).setDuration(200)
        .withEndAction(() -> done.setVisibility(View.INVISIBLE)).start(), 1500);
FrameLayout.LayoutParams lp = new FrameLayout.LayoutParams(WRAP, WRAP,
Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL);
lp.bottomMargin = dp(a, 96);
host.addView(t, lp);
fadeIn(t);
final boolean[] over = {false};
// যাওয়ার সময় আস্তে করে মিলিয়ে নিচে নেমে যায়
final Runnable away = () -> {
    t.animate().cancel();
    t.animate().alpha(0f).translationY(dp(a, 28)).setDuration(280)
            .withEndAction(() -> host.removeView(t)).start();
};
final Runnable end = () -> {
if (over[0]) {
return;
}
over[0] = true;
pendingUndo = null;
away.run();
expire.run();
};
pendingUndo = end;
new android.os.Handler(android.os.Looper.getMainLooper()).postDelayed(end, 6000);
u.setOnClickListener(v -> {
if (over[0]) {
return;
}
over[0] = true;
pendingUndo = null;
away.run();
undo.run();
});
}

static void toast(Activity a, Palette p, String msg) {
toast(a, p, msg, OK);
}

static void toast(final Activity a, Palette p, String msg, int type) {
final FrameLayout host = a.findViewById(android.R.id.content);
if (host == null || msg == null || msg.isEmpty()) {
return;
}
int icon = type == WARN ? IconView.WARN : (type == INFO ? IconView.INFO : IconView.CHECK);

final LinearLayout t = new LinearLayout(a);
t.setGravity(Gravity.CENTER_VERTICAL);
t.setPadding(dp(a, 12), dp(a, 8), dp(a, 18), dp(a, 8));
t.setBackground(fill(p.text, dp(a, 26)));
t.setElevation(dp(a, 8));
boolean plain = true;
if (!plain) {
t.addView(new IconView(a, icon, p.bg), new LinearLayout.LayoutParams(dp(a, 28), dp(a, 28)));
}
TextView m = txt(a, msg, 14, p.bg, false);
m.setPadding(plain ? dp(a, 6) : dp(a, 8), plain ? dp(a, 8) : 0, 0, plain ? dp(a, 8) : 0);
t.addView(m, new LinearLayout.LayoutParams(WRAP, WRAP));

FrameLayout.LayoutParams lp = new FrameLayout.LayoutParams(WRAP, WRAP,
Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL);
lp.bottomMargin = dp(a, 96);
lp.leftMargin = dp(a, 24);
lp.rightMargin = dp(a, 24);
android.view.View old = host.findViewWithTag("toast");
if (old != null) {
host.removeView(old);
}
t.setTag("toast");
host.addView(t, lp);

t.setAlpha(0f);
t.setTranslationY(dp(a, 24));
t.animate().alpha(1f).translationY(0f).setDuration(200).start();
t.postDelayed(() -> t.animate().alpha(0f).translationY(dp(a, 24)).setDuration(250)
.withEndAction(() -> host.removeView(t)).start(), 2800);
}

// =====================================================================
// ৩) বাক্সের কাঠামো (আইকন + শিরোনাম, নিচে ভেতরের অংশ)
// =====================================================================

     static void askDuplicate(Activity a, Palette p, String name,
        final java.util.function.BiConsumer<Integer, Boolean> pick) {
    Shell sh = shell(a, p, IconView.WARN, p.text, Lang.t("Same name found", "একই নাম পাওয়া গেছে"));
    // বিস্ময়সূচক চিহ্নের জায়গায় ডুপ্লিকেট আইকন (থিমের রঙে)
    byte[] png = android.util.Base64.decode(Icons.DUPLICATE, android.util.Base64.DEFAULT);
    android.widget.ImageView icon = new android.widget.ImageView(a);
    icon.setImageBitmap(android.graphics.BitmapFactory.decodeByteArray(png, 0, png.length));
    icon.setColorFilter(p.text);
    LinearLayout head = (LinearLayout) sh.root.getChildAt(0);
    android.view.ViewGroup.LayoutParams size = head.getChildAt(0).getLayoutParams();
    head.removeViewAt(0);
    head.addView(icon, 0, size);
    TextView msg = txt(a, Lang.t("“" + name + "” is already here. Do you want to keep this book?",
            "“" + name + "” আগে থেকেই আছে। বইটি কী করবেন?"), 15, p.sub, false);
    msg.setLineSpacing(0f, 1.25f);
    msg.setPadding(0, dp(a, 4), 0, dp(a, 14));
    sh.body.addView(msg);
    final android.widget.CheckBox box = new android.widget.CheckBox(a);
    // ঘরে টিকের বদলে গোল; বাছা হলে সাদা ভরাট
    android.graphics.drawable.StateListDrawable round = new android.graphics.drawable.StateListDrawable();
    for (boolean on : new boolean[]{true, false}) {
        android.graphics.drawable.GradientDrawable o = new android.graphics.drawable.GradientDrawable();
        o.setShape(android.graphics.drawable.GradientDrawable.OVAL);
        o.setSize(dp(a, 20), dp(a, 20));
        o.setColor(on ? 0xFFFFFFFF : 0);
        o.setStroke(dp(a, on && !p.dark ? 5 : 2), on ? p.text : p.sub);
        round.addState(on ? new int[]{android.R.attr.state_checked} : new int[]{}, o);
    }
    box.setButtonDrawable(round);
    box.setText(Lang.t("Do the same for the rest", "বাকিগুলোর জন্যও একই"));
    box.setTextColor(p.sub);
    box.setPadding(dp(a, 6), dp(a, 8), 0, dp(a, 8));
    sh.body.addView(box);
    final Dialog d = make(a, sh.root, false);
    TextView[] b = {
            solid(a, p, Lang.t("Replace", "রিপ্লেস"), false),
            outline(a, p, Lang.t("Keep both", "দুটোই রাখুন")),
            outline(a, p, Lang.t("Don't add", "যোগ নয়"))};
    final int[] value = {Dup.REPLACE, Dup.BOTH, Dup.SKIP};
    LinearLayout row = new LinearLayout(a);
    row.setPadding(0, dp(a, 18), 0, 0);
    for (int i = 0; i < b.length; i++) {
        final int v = value[i];
        b[i].setTextSize(13);
        b[i].setPadding(dp(a, 4), dp(a, 12), dp(a, 4), dp(a, 12));
        b[i].setOnClickListener(x -> {
            d.dismiss();
            pick.accept(v, box.isChecked());
        });
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, MATCH, 1f);
        lp.leftMargin = i == 0 ? 0 : dp(a, 8);
        row.addView(b[i], lp);
    }
    sh.body.addView(row);
    d.show();
    }

private static Dialog make(Activity a, final View content, boolean cancelable) {
Dialog d = new Dialog(a);
d.requestWindowFeature(Window.FEATURE_NO_TITLE);
d.setContentView(content);
d.setCancelable(cancelable);
d.setCanceledOnTouchOutside(cancelable);
Window w = d.getWindow();
ReadMode.apply(a, w);
if (w != null) {
w.setBackgroundDrawable(new ColorDrawable(Color.TRANSPARENT));
int width = Math.min(dp(a, 340), (int) (a.getResources().getDisplayMetrics().widthPixels * 0.9f));
w.setLayout(width, WindowManager.LayoutParams.WRAP_CONTENT);
w.setDimAmount(0.6f);
}
// ধীরে ফুটে ওঠার ছোট অ্যানিমেশন
content.setAlpha(0f);
content.setScaleX(0.94f);
content.setScaleY(0.94f);
d.setOnShowListener(x -> content.animate().alpha(1f).scaleX(1f).scaleY(1f).setDuration(160).start());
return d;
}

private static final class Shell {
final LinearLayout root;   // পুরো বাক্স
final LinearLayout body;   // ভেতরের অংশ (এখানে লেখা/বোতাম যোগ হয়)

Shell(LinearLayout r, LinearLayout b) {
root = r;
body = b;
}
}

/** আইকন + শিরোনাম, নিচে ফাঁকা ভেতরের অংশ। iconColor সাধারণত p.text, মোছার বাক্সে লাল। */
private static Shell shell(Activity a, Palette p, int icon, int iconColor, String title) {
LinearLayout root = new LinearLayout(a);
root.setOrientation(LinearLayout.VERTICAL);
root.setBackground(p.box(a, p.card, p.line, 24));

LinearLayout head = new LinearLayout(a);
head.setGravity(Gravity.CENTER_VERTICAL);
head.setPadding(dp(a, 20), dp(a, 20), dp(a, 20), dp(a, 4));
head.addView(new IconView(a, icon, iconColor), new LinearLayout.LayoutParams(dp(a, 30), dp(a, 30)));
TextView t = txt(a, title, 18, p.title, true);
t.setPadding(dp(a, 10), 0, 0, 0);
t.setMaxLines(2);
t.setEllipsize(TextUtils.TruncateAt.END);
head.addView(t, new LinearLayout.LayoutParams(0, WRAP, 1f));
root.addView(head, new LinearLayout.LayoutParams(MATCH, WRAP));

LinearLayout body = new LinearLayout(a);
body.setOrientation(LinearLayout.VERTICAL);
body.setPadding(dp(a, 20), dp(a, 10), dp(a, 20), dp(a, 18));
root.addView(body, new LinearLayout.LayoutParams(MATCH, WRAP));
return new Shell(root, body);
}

/** ভরা বোতাম (মূল কাজ)। danger = true হলে লাল (মোছা)। */
private static TextView solid(Activity a, Palette p, String label, boolean danger) {
TextView b = txt(a, label, 15, danger ? Color.WHITE : mainText(p), true);
b.setGravity(Gravity.CENTER);
b.setPadding(dp(a, 16), dp(a, 12), dp(a, 16), dp(a, 12));
b.setBackground(fill(danger ? RED : mainFill(p), dp(a, 22)));
return b;
}

/** রেখা-ঘেরা বোতাম ("Cancel")। */
private static TextView outline(Activity a, Palette p, String label) {
TextView b = txt(a, label, 15, p.title, true);
b.setGravity(Gravity.CENTER);
b.setPadding(dp(a, 16), dp(a, 12), dp(a, 16), dp(a, 12));
b.setBackground(p.box(a, p.card, p.line, 22));
return b;
}

/** দুটি বোতাম পাশাপাশি সমান মাপে। */
private static LinearLayout pair(Activity a, TextView left, TextView right) {
LinearLayout r = new LinearLayout(a);
LinearLayout.LayoutParams l = new LinearLayout.LayoutParams(0, WRAP, 1f);
l.rightMargin = dp(a, 6);
LinearLayout.LayoutParams rr = new LinearLayout.LayoutParams(0, WRAP, 1f);
rr.leftMargin = dp(a, 6);
r.addView(left, l);
r.addView(right, rr);
return r;
}

/**
* সেটিংস ও অনুমতির পর্দার বোতাম।
* style: 0 = সাধারণ (রেখা-ঘেরা), 1 = মূল বোতাম, 2 = মোছার বোতাম (লাল)।
*/
static TextView button(Context c, Palette p, String label, int style) {
TextView b = Palette.tv(c, label, 15, p.title, true);
b.setGravity(Gravity.CENTER);
b.setPadding(dp(c, 18), dp(c, 11), dp(c, 18), dp(c, 11));
if (style == 1) {
b.setTextColor(mainText(p));
b.setBackground(p.box(c, mainFill(p), 0, 20));
} else if (style == 2) {
b.setTextColor(Color.WHITE);
b.setBackground(p.box(c, RED, 0, 20));
} else {
b.setBackground(p.box(c, p.card, p.line, 20));
}
return b;
}

/** ডেভেলপারের মেসেজ। OK বা লিংক চাপলে বাক্স বন্ধ হয় ও seen চলে; লিংকে Privacy & Manual খোলে, সেখান থেকে ফিরলে হোম। */
static Dialog notice(final Activity a, final Palette p, final Runnable seen) {
Shell sh = shell(a, p, IconView.INFO, p.title, Lang.t("Developer's Request", "ডেভেলপারের রিকোয়েস্ট"));
// আইকনের জায়গায় ছোট গোল বিন্দু
LinearLayout head = (LinearLayout) sh.root.getChildAt(0);
head.removeViewAt(0);
FrameLayout slot = new FrameLayout(a);
View dot = new View(a);
GradientDrawable round = new GradientDrawable();
round.setShape(GradientDrawable.OVAL);
round.setColor(p.title);
dot.setBackground(round);
slot.addView(dot, new FrameLayout.LayoutParams(dp(a, 8), dp(a, 8), Gravity.CENTER));
head.addView(slot, 0, new LinearLayout.LayoutParams(dp(a, 15), dp(a, 30)));

TextView msg = txt(a, Lang.t("If you have not read the manual and privacy yet, please read the privacy and manual.",
"যদি আপনি এখনো ম্যানুয়াল এবং প্রাইভেসি না পড়ে থাকেন, তাহলে প্রাইভেসি এবং ম্যানুয়াল পড়ে নিন।"), 15, p.body, false);
msg.setLineSpacing(0f, 1.25f);
msg.setPadding(0, dp(a, 4), 0, 0);
sh.body.addView(msg);

final Dialog d = make(a, sh.root, false);

TextView link = txt(a, "Privacy & Manual", 15, p.title, true);
link.setPaintFlags(link.getPaintFlags() | Paint.UNDERLINE_TEXT_FLAG);
link.setPadding(0, dp(a, 22), 0, dp(a, 10));
link.setOnClickListener(v -> {
d.dismiss();
seen.run();
InfoPage.show(a, p);
});
sh.body.addView(link, new LinearLayout.LayoutParams(WRAP, WRAP));

TextView ok = solid(a, p, "OK", false);
ok.setPadding(0, 0, 0, 0);
ok.setOnClickListener(v -> {
d.dismiss();
seen.run();
});
// ছবির বোতামের (96×44dp) চেয়ে ঠিক ১ পিক্সেল ছোট
LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(dp(a, 96) - 1, dp(a, 44) - 1);
lp.gravity = Gravity.END;
lp.topMargin = dp(a, 12);
lp.bottomMargin = dp(a, 2);
sh.body.addView(ok, lp);
d.show();
return d;
}

// =====================================================================
// ৪) নিশ্চিতকরণ (strong = true মানে মোছার কাজ, তাই লাল)
// =====================================================================

static void confirm(Activity a, Palette p, String title, String msg, String yes, String no,
boolean strong, final Runnable onYes) {
confirm(a, p, strong ? IconView.WARN : IconView.INFO, title, msg, yes, no, strong, onYes);
}

/** icon: বাক্সের বাঁ পাশের আইকন (বই মোছায় BOOK, বিভাগ মোছায় FOLDER)। */
static void confirm(Activity a, Palette p, int icon, String title, String msg, String yes, String no,
boolean strong, final Runnable onYes) {
Shell sh = shell(a, p, icon, icon == IconView.CANCELX ? 0xFFB71C1C : (strong ? RED : p.text), title);
TextView m = txt(a, msg, 15, p.sub, false);
m.setLineSpacing(0f, 1.15f);
m.setPadding(0, dp(a, 4), 0, dp(a, 20));
sh.body.addView(m);
final Dialog d = make(a, sh.root, true);
TextView n = outline(a, p, no);
n.setOnClickListener(v -> d.dismiss());
TextView y = solid(a, p, yes, strong);
y.setOnClickListener(v -> {
d.dismiss();
onYes.run();
});
sh.body.addView(pair(a, n, y));
d.show();
}

// =====================================================================
// ৫) লেখা নেওয়ার বাক্স
// =====================================================================

static void input(Activity a, Palette p, int icon, String title, String msg, String hint, int inputType,
String yes, final Consumer<String> onOk) {
input(a, p, icon, title, msg, hint, inputType, yes, null, onOk);
}

/** initial: বাক্স খুললে আগে থেকে বসানো লেখা (নাম বদলানোর সময় পুরোনো নাম)। */
static void input(Activity a, Palette p, int icon, String title, String msg, String hint, int inputType,
String yes, String initial, final Consumer<String> onOk) {
Shell sh = shell(a, p, icon, p.text, title);
if (msg != null) {
TextView m = txt(a, msg, 14, p.sub, false);
m.setPadding(0, dp(a, 4), 0, dp(a, 10));
sh.body.addView(m);
}
final EditText et = new EditText(a);
et.setInputType(inputType);
et.setHint(inputType == android.text.InputType.TYPE_CLASS_NUMBER ? hint : "");   // শুধু পৃষ্ঠা নম্বরের ঘরে সীমা দেখায়
if (initial != null) {
et.setText(initial);
et.setSelection(et.getText().length());
}
et.setTextSize(16);
et.setTextColor(p.body);
et.setHintTextColor(p.muted);
et.setTypeface(Typeface.create(FONT_BODY, Typeface.NORMAL));
et.setBackground(p.box(a, p.bg, p.line, 14));
et.setPadding(dp(a, 14), dp(a, 12), dp(a, 14), dp(a, 12));
LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(MATCH, WRAP);
lp.topMargin = dp(a, 6);
lp.bottomMargin = dp(a, 18);
sh.body.addView(et, lp);
final Dialog d = make(a, sh.root, true);
TextView n = outline(a, p, Lang.t("Cancel", "থাক"));
n.setOnClickListener(v -> d.dismiss());
TextView y = solid(a, p, yes, false);
y.setOnClickListener(v -> {
String s = et.getText().toString().trim();
if (!s.isEmpty()) {
d.dismiss();
onOk.accept(s);
}
});
sh.body.addView(pair(a, n, y));
Window w = d.getWindow();
if (w != null) {
w.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_STATE_VISIBLE
| WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE);
}
d.show();
et.requestFocus();
}

// =====================================================================
// ৬) তালিকা থেকে বাছাই (আইকনসহ সারি; মোছার সারি লাল)
// =====================================================================

/** icons: প্রতিটি সারির আইকন (null হলে সব সারিতে ফোল্ডার আইকন)। IconView.TRASH মানেই লাল সারি। */
static void choose(Activity a, Palette p, int headIcon, String title, String[] items, int[] icons,
final Consumer<Integer> pick) {
choose(a, p, headIcon, title, items, icons, pick, -1, null);
}

/** longIdx: যে সারিতে চেপে ধরলে (long-press) onLong চলবে (−১ হলে কোনো সারিতেই নয়)। */
static void choose(Activity a, Palette p, int headIcon, String title, String[] items, int[] icons,
final Consumer<Integer> pick, final int longIdx, final Runnable onLong) {
choose(a, p, headIcon, title, items, icons, pick, longIdx, onLong, 0, null);
}

/** প্রথম holdCount টি সারিতে চেপে ধরলে hold চলবে; তালিকার বাক্সটি খোলাই থাকে। */
static void choose(Activity a, Palette p, int headIcon, String title, String[] items, int[] icons,
final Consumer<Integer> pick, final int longIdx, final Runnable onLong,
final int holdCount, final java.util.function.BiConsumer<Integer, Dialog> hold) {
final boolean single = oneLine;
final boolean bare = noArrow;
final boolean stay = sticky;
final int bareAt = noArrowAt;
noArrowAt = -1;
oneLine = false;
noArrow = false;
sticky = false;
Shell sh = shell(a, p, headIcon, p.text, title);
final Dialog d = make(a, sh.root, !stay);
LinearLayout list = new LinearLayout(a);
list.setOrientation(LinearLayout.VERTICAL);
for (int i = 0; i < items.length; i++) {
final int idx = i;
int icon = (icons != null && i < icons.length) ? icons[i] : IconView.FOLDER;
int color = icon == IconView.TRASH ? RED : p.body;
LinearLayout row = new LinearLayout(a);
row.setGravity(Gravity.CENTER_VERTICAL);
row.setPadding(dp(a, 14), dp(a, 12), dp(a, 14), dp(a, 12));
row.setBackground(p.box(a, p.bg, p.line, 16));
if (icon == ViewMenu.ZIP_ICON) {
    row.addView(ViewMenu.zipIcon(a, color), new LinearLayout.LayoutParams(dp(a, 28), dp(a, 28)));
} else if (icon != 0) {
row.addView(new IconView(a, icon, color), new LinearLayout.LayoutParams(dp(a, 28), dp(a, 28)));
}
TextView t = txt(a, items[i], 16, color, false);
t.setPadding(dp(a, 12), 0, dp(a, 8), 0);
row.addView(t, new LinearLayout.LayoutParams(0, WRAP, 1f));
if (single) {
    fitOneLine(t, 15, 11);
}
if ((!bare && i != bareAt && icon != IconView.BACK && icon != IconView.CANCELX)
        || items[i].equals(Lang.t("Move To Another Category", "অন্য বিভাগে নিন"))) {   // "ফিরে যান" ও "বাতিল" সারিতে ডানের › থাকে না
    row.addView(txt(a, "›", 22, p.sub, false));
}
row.setOnClickListener(v -> {
d.dismiss();
pick.accept(idx);
});
if (i < holdCount) {
row.setOnLongClickListener(v -> {
hold.accept(idx, d);
return true;
});
}
if (i == longIdx && onLong != null) {
row.setOnLongClickListener(v -> {
d.dismiss();
onLong.run();
return true;
});
}
LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(MATCH, WRAP);
lp.bottomMargin = dp(a, 8);
list.addView(row, lp);
}
ScrollView sv = new ScrollView(a);
sv.addView(list, new FrameLayout.LayoutParams(MATCH, WRAP));
sh.body.addView(sv, new LinearLayout.LayoutParams(MATCH, WRAP));
d.show();
}

// =====================================================================
// ৭) অগ্রগতির বাক্স
// =====================================================================

/** এক রঙের অগ্রগতির দাগ। */
static final class BarView extends View {
private final Paint track = new Paint(Paint.ANTI_ALIAS_FLAG);
private final Paint fill = new Paint(Paint.ANTI_ALIAS_FLAG);
private final RectF rf = new RectF();
private float value = 0f;

BarView(Context c, int trackColor, int fillColor) {
super(c);
track.setColor(trackColor);
fill.setColor(fillColor);
}

void setValue(float f) {
value = Math.max(0f, Math.min(1f, f));
invalidate();
}

@Override
protected void onDraw(Canvas c) {
float w = getWidth();
float h = getHeight();
float r = h / 2f;
rf.set(0, 0, w, h);
c.drawRoundRect(rf, r, r, track);
if (value > 0f) {
rf.set(0, 0, Math.max(h, w * value), h);
c.drawRoundRect(rf, r, r, fill);
}
}
}

static final class Prog {
private Dialog dialog;
private TextView msg;
private TextView pct;
private BarView bar;
private IconView close;
private Activity host;               // বাক্সটি এখন কোন পাতায়
private boolean background = false;  // true হলে অ্যাপ থেকে বের হলেও কাজ চলে
final java.util.concurrent.atomic.AtomicBoolean cancel = new java.util.concurrent.atomic.AtomicBoolean();
Runnable onCancel;
String title;
String message = Lang.t("Getting ready…", "প্রস্তুত হচ্ছে…");
int all = 0;
private String etaText = "";
// আগের কাজের গতি মনে রেখে সময়ের হিসাব
private android.content.SharedPreferences sp;
private String kind;
private volatile long bytes = 0;
volatile long idle = 0;        // অনুমতির বাক্সে অপেক্ষার সময়
volatile boolean spoiled;      // বই বাদ গেলে এই কাজ থেকে গতি শেখে না

void plan(android.content.Context c, String k, long total) {
    sp = c.getApplicationContext().getSharedPreferences("boighor_speed", 0);
    kind = k;
    bytes = total;
}
void check() {
if (cancel.get()) {
throw new java.util.concurrent.CancellationException();
}
}
Prog(String t) {
title = t;
}

/** শুধু UI থ্রেড থেকে ডাকতে হবে। */
TextView eta;
private int index = 0, count = 1;
private long start = 0;

/** i নম্বর ফাইল (০ থেকে), মোট n টি। শুধু UI থ্রেড থেকে। */
void item(int i, int n) {
index = i;
count = Math.max(1, n);
}

void set(String m, int percent) {
if (cancel.get()) {
return;
}
int total = percent;
if (count > 1) {
total = (index * 100 + percent) / count;
int nl = m.indexOf('\n');
String own = "  " + Palette.bn(percent) + "%";
m = nl < 0 ? m + own : m.substring(0, nl) + own + m.substring(nl);
}
boolean changed = total != all;
message = m;
all = total;
long now = android.os.SystemClock.elapsedRealtime();
if (start == 0) {
start = now;
}
long spent = now - start - idle;
float rate = sp == null || bytes <= 0 ? 0 : sp.getFloat(kind, 0);   // প্রতি MB-তে ms
long left = -1;
if (rate > 0) {
    // শুরুতে আগের গতির হিসাব, কাজ যত এগোয় তত এখনকার গতির ওপর ভরসা
    long before = (long) (rate * bytes / 1048576f) - spent;
    long live = all >= 2 ? spent * (100 - all) / all : before;
    float w = before <= 0 && all >= 2 ? 1f : all / 100f;
    left = Math.max(0, (long) (w * live + (1 - w) * before));
} else if (all >= 2 && spent > 2000) {
    left = spent * (100 - all) / all;
}
if (left >= 0 && all < 100) {
    long sec = left / 1000 + 1;
    etaText = sec < 60 ? Palette.bn(sec) + Lang.t(" sec left", " সেকেন্ড বাকি")
            : Palette.bn((sec + 59) / 60) + Lang.t(" min left", " মিনিট বাকি");
} else {
    etaText = "";
}
draw();
if (background && changed) {
JobService.update();
}
}

private void draw() {
if (dialog == null) {
return;
}
if (cancel.get()) {
msg.setText(Lang.t("Cancelling…", "ক্যান্সেলিং…"));
pct.setText("");
close.setVisibility(View.GONE);
return;
}
msg.setText(message);
pct.setText(Palette.bn(all) + "%");
bar.setValue(all / 100f);
eta.setText(etaText);
}

/** অগ্রগতির বাক্সটি a পাতায় দেখায় (আগে অন্য পাতায় থাকলে সেখান থেকে সরিয়ে)। */
void attach(Activity a) {
if (host == a && dialog != null && dialog.isShowing()) {
return;
}
hide();
Palette p = Palette.load(a);
Shell sh = shell(a, p, IconView.BOOK, p.text, title);
TextView m = txt(a, message, 14, p.sub, false);
m.setPadding(0, dp(a, 4), 0, dp(a, 16));
sh.body.addView(m);
BarView b = new BarView(a, p.line, mainFill(p));
TextView left = txt(a, "", 12, p.sub, false);
left.setGravity(Gravity.END);
left.setPadding(0, 0, 0, dp(a, 4));
sh.body.addView(left, new LinearLayout.LayoutParams(MATCH, WRAP));
sh.body.addView(b, new LinearLayout.LayoutParams(MATCH, dp(a, 10)));
TextView pc = txt(a, Palette.bn(0) + "%", 16, p.body, false);
pc.setGravity(Gravity.END);
pc.setPadding(0, dp(a, 10), 0, dp(a, 2));
sh.body.addView(pc, new LinearLayout.LayoutParams(MATCH, WRAP));
FrameLayout wrap = new FrameLayout(a);
wrap.addView(sh.root);
IconView x = new IconView(a, IconView.XMARK, p.sub);
x.setPadding(dp(a, 5), dp(a, 5), dp(a, 5), dp(a, 5));
FrameLayout.LayoutParams xl = new FrameLayout.LayoutParams(dp(a, 30), dp(a, 30), Gravity.TOP | Gravity.END);
xl.setMargins(0, dp(a, 8), dp(a, 8), 0);
wrap.addView(x, xl);
Dialog d = make(a, wrap, false);
if (background) {   // পিছনের বোতাম: কাজ চালু রেখে অ্যাপ থেকে বের
d.setOnKeyListener((dd, key, ev) -> {
if (key != android.view.KeyEvent.KEYCODE_BACK) {
return false;
}
if (ev.getAction() == android.view.KeyEvent.ACTION_UP) {
a.moveTaskToBack(true);
}
return true;
});
}
x.setOnClickListener(v -> confirm(a, p, IconView.CANCELX, Lang.t("Cancel?", "বাতিল করবেন?"),
Lang.t("Are you sure? All progress will be undone.", "আপনি কি নিশ্চিত? এ পর্যন্ত যা হয়েছে সব বাদ হয়ে আগের অবস্থায় ফিরে যাবে।"),
Lang.t("Yes", "হ্যাঁ, নিশ্চিত"), Lang.t("No", "না"), true, () -> {
if (dialog == null) {
return;
}
cancel.set(true);
draw();
if (onCancel != null) {
onCancel.run();
}
}));
dialog = d;
host = a;
msg = m;
pct = pc;
bar = b;
eta = left;
close = x;
d.show();
draw();
}

private void hide() {
if (dialog != null) {
try {
dialog.dismiss();
} catch (Exception e) {
// পাতাটি আর নেই
}
dialog = null;
host = null;
}
}

/** a পাতা বন্ধ হলে তার বাক্স সরায় (কাজ চলতে থাকে)। */
void detach(Activity a) {
if (host == a) {
hide();
}
}

void dismiss() {
    // কাজ শেষে এই ফোনের গতি মনে রাখা (আগের হিসাবের সাথে গড় করে)
    if (sp != null && bytes > 1048576 && start > 0 && all >= 80 && !spoiled && !cancel.get()) {
        long spent = android.os.SystemClock.elapsedRealtime() - start - idle;
        float now = spent * 1048576f / bytes;
        float old = sp.getFloat(kind, 0);
        sp.edit().putFloat(kind, old > 0 ? (old + now) / 2 : now).apply();
        sp = null;
    }
hide();
if (background) {
Jobs.end(this);
}
}
}

static Prog progress(Activity a, Palette p, String title) {
Prog pg = new Prog(title);
pg.attach(a);
return pg;
}

/** progress-এর মতোই, তবে অ্যাপ থেকে বের হলেও কাজ চলে আর নোটিফিকেশনে অগ্রগতি দেখায়। */
static Prog job(Activity a, Palette p, String title) {
Prog pg = new Prog(title);
pg.background = true;
pg.attach(a);
Jobs.begin(a, pg);
return pg;
}

// =====================================================================
// ছোট ছোট অ্যানিমেশন: সারি সরে যাওয়া, তালিকা ভেসে ওঠা, বোতাম ছোট হয়ে মেলানো
// =====================================================================

/** একটি সারি ডান দিকে সরে মিলিয়ে যায়, তারপর তার জায়গাটা নরমভাবে গুটিয়ে যায়; শেষে after চলে। */
static void slideOut(final View row, final Runnable after) {
if (row == null || row.getParent() == null || !(row.getParent() instanceof ViewGroup)
|| !(row.getLayoutParams() instanceof ViewGroup.MarginLayoutParams)) {
after.run();
return;
}
lock(row);
final ViewGroup parent = (ViewGroup) row.getParent();
final ViewGroup.MarginLayoutParams lp = (ViewGroup.MarginLayoutParams) row.getLayoutParams();
final float gap = -(row.getHeight() + lp.topMargin + lp.bottomMargin);
final int idx = parent.indexOfChild(row);
final java.util.ArrayList<View> below = new java.util.ArrayList<View>();
for (int i = idx + 1; i < parent.getChildCount(); i++) {
View v = parent.getChildAt(i);
v.setLayerType(View.LAYER_TYPE_HARDWARE, null);
below.add(v);
}
row.setLayerType(View.LAYER_TYPE_HARDWARE, null);
final float slide = dp(row.getContext(), 64);
ValueAnimator va = ValueAnimator.ofFloat(0f, 1f);
va.setDuration(260);
va.setInterpolator(new android.view.animation.DecelerateInterpolator(1.4f));
va.addUpdateListener(x -> {
float f = (Float) x.getAnimatedValue();
row.setAlpha(1f - Math.min(1f, f * 1.5f));
row.setTranslationX(slide * f);
for (View v : below) {
v.setTranslationY(gap * f);   // নিচের সারিগুলো শুধু সরে ওঠে, লেআউট বারবার হিসাব হয় না
}
});
va.addListener(new AnimatorListenerAdapter() {
@Override
public void onAnimationEnd(Animator animation) {
after.run();   // এখানে তালিকা নতুন করে আঁকা হয়, তাই আর কিছু ফেরানোর দরকার নেই
}
});
va.start();
}

/** একটি বোতাম ছোট হয়ে মিলিয়ে যায়; শেষে after চলে। */
static void shrinkOut(View v, Runnable after) {
lock(v);
v.animate().alpha(0f).scaleX(0.6f).scaleY(0.6f).setDuration(160).withEndAction(after).start();
}

/** লোডিংয়ের সময় তালিকার ছাঁচ (skeleton)। */
static View skeleton(Context c, Palette p) {
LinearLayout box = new LinearLayout(c);
box.setOrientation(LinearLayout.VERTICAL);
for (int i = 0; i < 6; i++) {
View v = new View(c);
v.setBackground(p.box(c, p.line, 0, 14));
LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(MATCH, dp(c, 52));
lp.bottomMargin = dp(c, 10);
box.addView(v, lp);
}
ValueAnimator a = ValueAnimator.ofFloat(1f, 0.4f);
a.setDuration(700);
a.setRepeatMode(ValueAnimator.REVERSE);
a.setRepeatCount(ValueAnimator.INFINITE);
a.addUpdateListener(x -> box.setAlpha((Float) x.getAnimatedValue()));
box.addOnAttachStateChangeListener(new View.OnAttachStateChangeListener() {
public void onViewAttachedToWindow(View v) {
a.start();
}
public void onViewDetachedFromWindow(View v) {
a.cancel();
}
});
return box;
}
/** তালিকা একটু নিচ থেকে উঠে নরমভাবে ভেসে ওঠে। */
static void fadeIn(View v) {
v.animate().cancel();
v.setAlpha(0f);
v.setTranslationY(dp(v.getContext(), 12));
v.animate().alpha(1f).translationY(0f).setDuration(220).start();
}

/** অ্যানিমেশন চলার সময় দ্বিতীয়বার চাপ যেন কাজ না করে। */
private static void lock(View v) {
v.setEnabled(false);
v.setClickable(false);
v.setLongClickable(false);
if (v instanceof ViewGroup) {
ViewGroup g = (ViewGroup) v;
for (int i = 0; i < g.getChildCount(); i++) {
lock(g.getChildAt(i));
}
}
}
}
BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/PageCache.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Color;
import android.graphics.pdf.PdfRenderer;
import android.os.ParcelFileDescriptor;
import android.util.DisplayMetrics;
import android.util.LruCache;

import java.io.BufferedOutputStream;
import java.io.File;
import java.io.FileOutputStream;
import java.util.concurrent.atomic.AtomicBoolean;

/**
* পৃষ্ঠার ছবির স্থায়ী ক্যাশ — বই খুললে কোনো পাতাই যেন "লোড" না হয়।
*
* কীভাবে কাজ করে:
*   ১) বই যোগ করার সময় (MainActivity) সব পাতার ছবি একবারেই বানিয়ে ফোনের ফোল্ডারে রাখা হয় (warm)।
*   ২) বই খুললে পাতা সরাসরি সেই ছবি থেকে আসে; PDF খোলা বা আঁকার অপেক্ষা লাগে না।
*   ৩) মেমরি-ক্যাশ সব বইয়ের জন্য একটাই, তাই আবার খুললে আরও দ্রুত।
*   ৪) যে পুরোনো বইয়ে এই ছবি নেই, সেটি প্রথমবার খুললে পেছনে বসে সব পাতা বানিয়ে রাখে।
* বই চিরতরে মুছলে এর ছবিও মোছে (Store দেখুন)।
*/
final class PageCache {
interface Progress {
void step(int done, int total);
}

private static LruCache<String, Bitmap> mem;

private PageCache() {
}

static synchronized LruCache<String, Bitmap> mem() {
if (mem == null) {
long max = Math.max(Runtime.getRuntime().maxMemory() / 3, 64L * 1024L * 1024L);
mem = new LruCache<String, Bitmap>((int) Math.min(Integer.MAX_VALUE, max)) {
@Override
protected int sizeOf(String key, Bitmap value) {
return value.getByteCount();
}
};
}
return mem;
}

/** পাতার ছবির প্রস্থ: পর্দার প্রস্থ (অ্যাপ সোজা অবস্থায় আটকানো)। বই যোগ ও পড়া দুই জায়গায় একই মাপ। */
static int width(Context c) {
int screen = screenWidth(c);
// পর্দার চেয়ে দেড় গুণ বড় ছবি বানানো হয়, নামানোর সময় লেখা ধারালো থাকে — জুম না করেই পরিষ্কার দেখায়
return Math.max(screen, Math.min(Math.round(screen * 1.5f), 1600));
}

/** পর্দার প্রস্থ (আগের সংস্করণে পাতার ছবি এই মাপেই ছিল; পুরোনো ছবি পাওয়া গেলে অপেক্ষা ছাড়াই দেখাতে কাজে লাগে)। */
static int screenWidth(Context c) {
DisplayMetrics dm = c.getResources().getDisplayMetrics();
return Math.min(dm.widthPixels, dm.heightPixels);
}

/** নতুন মাপের ছবি পুরো তৈরি হয়ে গেলে অন্য মাপের পুরোনো ছবি মুছে জায়গা ফেরত দেয়। */
private static void removeOtherWidths(File dir, int keep) {
File[] files = dir.listFiles();
if (files == null) {
return;
}
for (File f : files) {
String n = f.getName();
String w = null;
if (n.startsWith("done_")) {
w = n.substring(5);
} else if (n.endsWith(".jpg") && n.indexOf('_') > 0) {
w = n.substring(0, n.indexOf('_'));
}
if (w != null && w.matches("\\d+") && !w.equals(Integer.toString(keep))) {
f.delete();
}
}
}

static File file(File dir, int width, int page) {
return new File(dir, width + "_" + page + ".jpg");
}

static boolean isComplete(File dir, int width) {
return new File(dir, "done_" + width).exists();
}

private static void markComplete(File dir, int width) {
try {
new File(dir, "done_" + width).createNewFile();
} catch (Exception e) {
// ignore
}
}

/** সেভ করা পাতা পড়ে; না থাকলে null। নষ্ট ফাইল হলে মুছে দেয় (পরে আবার বানানো হবে)। */
static Bitmap readDisk(File f) {
if (f == null || !f.exists()) {
return null;
}
Bitmap b = null;
try {
BitmapFactory.Options o = new BitmapFactory.Options();
o.inPreferredConfig = Bitmap.Config.ARGB_8888;
b = BitmapFactory.decodeFile(f.getAbsolutePath(), o);
} catch (Throwable e) {
b = null;
}
if (b == null) {
f.delete();
}
return b;
}

/** পাতাটি ডিস্কে রাখে (আগে অস্থায়ী ফাইলে লিখে নাম বদলায়, তাই অর্ধেক ফাইল কখনো থাকে না)। */
static boolean writeDisk(File f, Bitmap b) {
if (f == null || b == null) {
return false;
}
File tmp = new File(f.getPath() + "." + System.nanoTime() + ".tmp");
try {
File parent = f.getParentFile();
if (parent != null && !parent.exists()) {
parent.mkdirs();
}
try (BufferedOutputStream o = new BufferedOutputStream(new FileOutputStream(tmp))) {
if (!b.compress(Bitmap.CompressFormat.JPEG, 94, o)) {
throw new IllegalStateException("compress failed");
}
}
if (!tmp.renameTo(f)) {
throw new IllegalStateException("rename failed");
}
return true;
} catch (Throwable e) {
tmp.delete();
return false;
}
}

/** একটি বইয়ের সব সেভ করা পাতা মোছে। */
static void clear(File dir) {
if (dir == null) {
return;
}
File[] files = dir.listFiles();
if (files != null) {
for (File f : files) {
f.delete();
}
}
dir.delete();
}

/**
* বইয়ের সব পাতার ছবি বানিয়ে dir-এ রাখে (যে পাতার ছবি আগে থেকেই আছে সেটি বাদ যায়)।
* নিজের আলাদা PdfRenderer খোলে, তাই পড়ার সময় চালালেও পড়ায় বাধা দেয় না।
* সব পাতা সফল হলে "done" চিহ্ন রাখে। cancel চাপলে মাঝপথে থামে (পরের বার বাকিটা করবে)।
*/
static boolean warm(File pdf, File dir, int width, Progress progress, AtomicBoolean cancel) {
if (isComplete(dir, width)) {
return true;
}
ParcelFileDescriptor d = null;
PdfRenderer r = null;
try {
d = ParcelFileDescriptor.open(pdf, ParcelFileDescriptor.MODE_READ_ONLY);
r = new PdfRenderer(d);
int n = r.getPageCount();
if (n <= 0) {
return false;
}
int failed = 0;
int streak = 0;
for (int i = 0; i < n; i++) {
if (cancel != null && cancel.get()) {
return false;
}
File f = file(dir, width, i);
if (!f.exists()) {
boolean ok = false;
try {
PdfRenderer.Page pg = r.openPage(i);
Bitmap b = null;
try {
int bh = Math.max(1, Math.round(width * (float) pg.getHeight() / pg.getWidth()));
b = Bitmap.createBitmap(width, bh, Bitmap.Config.ARGB_8888);
b.eraseColor(Color.WHITE);
pg.render(b, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY);
ok = writeDisk(f, b);
} finally {
pg.close();
if (b != null) {
b.recycle();
}
}
} catch (Throwable e) {
ok = false;
}
if (ok) {
streak = 0;
} else {
failed++;
streak++;
if (streak >= 5) {
return false;   // ফোনে জায়গা নেই বা PDF নষ্ট; আর চেষ্টা নয়
}
}
}
if (progress != null) {
progress.step(i + 1, n);
}
}
if (failed == 0) {
markComplete(dir, width);
removeOtherWidths(dir, width);
}
return failed == 0;
} catch (Throwable e) {
return false;
} finally {
try {
if (r != null) {
r.close();
}
if (d != null) {
d.close();
}
} catch (Exception e) {
// ignore
}
}
}
}
BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/Drive.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.accounts.Account;
import android.accounts.AccountManager;
import android.app.Activity;
import android.app.Dialog;
import android.content.Intent;
import android.os.Bundle;
import android.view.Gravity;
import android.view.KeyEvent;
import android.view.ViewGroup;
import android.view.WindowManager;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.net.URLEncoder;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;

/** গুগল ড্রাইভের "Books" ফোল্ডার থেকে বই আনা ও সেখানে পাঠানো। */
final class Drive {
static final int REQ_ACCOUNT = 91;
private static final String SCOPE = "oauth2:https://www.googleapis.com/auth/drive";
private static final String API = "https://www.googleapis.com/drive/v3/files";
private static final String DIR = "application/vnd.google-apps.folder";

/** ড্রাইভের একটি ফোল্ডার বা PDF; up = Books-এর নিচে এর ওপরের ফোল্ডারগুলো। */
private static final class Node {
String id;
String name;
boolean dir;
long size;
boolean appFolder;   // অ্যাপের "ফোল্ডার" (নইলে বিভাগ)
int ord = -1;        // অ্যাপের সাজানোর ক্রম; -1 = জানা নেই
ArrayList<Node> up = new ArrayList<Node>();
}

private final Activity act;
private final Palette pal;
private final Store store;
private Account account;
private volatile String token;
private Runnable after;

private Dialog browser;
private LinearLayout list;
private TextView head;
private TextView done;
private TextView all;
private final ArrayList<Node> stack = new ArrayList<Node>();
private final ArrayList<Node> shown = new ArrayList<Node>();
private final LinkedHashMap<String, Node> sel = new LinkedHashMap<String, Node>();
private Node root;
private int loadNo;
private final ArrayList<String> madeIds = new ArrayList<String>();
private final ArrayList<Object[]> oldOrds = new ArrayList<Object[]>();
private Placer placer;
/** ড্রাইভের ফোল্ডার id -> তার নির্দেশনা-ফাইল (bookshelf-info.txt)। */
private final HashMap<String, FolderPlan.Info> infos = new HashMap<String, FolderPlan.Info>();

// ইমপোর্ট শুরুর সময় অ্যাপে যে বিভাগ ও ফোল্ডার খোলা ছিল
String toCat;
String toFolder;

Drive(Activity a, Palette p, Store s) {
act = a;
pal = p;
store = s;
}

// ---------------------------------------------------------------- অ্যাকাউন্ট

/** সেভ করা অ্যাকাউন্ট থাকলে সেটি আর "Other" দেখায়; না থাকলে সরাসরি গুগলের তালিকা। */
void start(Runnable next) {
after = next;
final ArrayList<String> saved = accounts();
if (saved.isEmpty()) {
pickAccount();
return;
}
String[] items = new String[saved.size() + 1];
int[] icons = new int[items.length];   // 0 = ইমেইলের পাশে কোনো আইকন নেই
for (int k = 0; k < saved.size(); k++) {
items[k] = saved.get(k);
}
items[saved.size()] = Lang.t("Other Account", "অন্যান্য");
icons[saved.size()] = IconView.PLUS;
Ui.choose(act, pal, IconView.GDRIVE, Lang.t("Google Account", "গুগল অ্যাকাউন্ট"), items, icons,
which -> {
if (which < saved.size()) {
login(saved.get(which));
} else {
pickAccount();
}
}, -1, null, saved.size(), (which, box) -> Ui.confirm(act, pal, IconView.TRASH,
Lang.t("Remove account?", "অ্যাকাউন্ট মুছবেন?"),
saved.get(which) + "\n" + Lang.t("It will only be removed from this list.", "শুধু এই তালিকা থেকে মুছে যাবে।"),
Lang.t("Delete", "মুছুন"), Lang.t("Cancel", "থাক"), true, () -> {
box.dismiss();
forget(saved.get(which));
if (!accounts().isEmpty()) {
start(after);
}
}));
}

/** তালিকা থেকে একটি অ্যাকাউন্ট সরায়। */
private void forget(String name) {
ArrayList<String> r = accounts();
r.remove(name);
act.getSharedPreferences("drive", 0).edit()
.putString("accounts", android.text.TextUtils.join("\n", r)).remove("account").apply();
}

/** আগে ব্যবহার করা সব অ্যাকাউন্ট (আগের ভার্সনে রাখা একটিসহ)। */
private ArrayList<String> accounts() {
android.content.SharedPreferences sp = act.getSharedPreferences("drive", 0);
ArrayList<String> r = new ArrayList<String>();
for (String a : (sp.getString("accounts", "") + "\n" + sp.getString("account", "")).split("\n")) {
if (!a.isEmpty() && !r.contains(a)) {
r.add(a);
}
}
return r;
}

private void remember(String name) {
ArrayList<String> r = accounts();
if (!r.contains(name)) {
r.add(name);
}
act.getSharedPreferences("drive", 0).edit()
.putString("accounts", android.text.TextUtils.join("\n", r)).apply();
}

private void pickAccount() {
try {
act.startActivityForResult(AccountManager.newChooseAccountIntent(null, null,
new String[]{"com.google"}, null, null, null, null), REQ_ACCOUNT);
} catch (Exception e) {
fail(e);
}
}

void onAccount(int result, Intent data) {
if (result == Activity.RESULT_OK && data != null) {
String name = data.getStringExtra(AccountManager.KEY_ACCOUNT_NAME);
if (name != null) {
login(name);
}
}
}

private void login(final String name) {
account = new Account(name, "com.google");
final Ui.Prog wait = Ui.progress(act, pal, Lang.t("Connecting to Drive", "ড্রাইভে যুক্ত হচ্ছে"));
wait.onCancel = wait::dismiss;
AccountManager.get(act).getAuthToken(account, SCOPE, null, act, future -> {
wait.dismiss();
if (wait.cancel.get()) {
return;
}
try {
Bundle b = future.getResult();
token = b.getString(AccountManager.KEY_AUTHTOKEN);
if (token == null) {
throw new IOException("no token");
}
remember(name);
after.run();
} catch (android.accounts.OperationCanceledException e) {
// ব্যবহারকারী বাতিল করেছেন
} catch (Exception e) {
fail(e);
}
}, null);
}

private void fail(Exception e) {
Ui.toast(act, pal, Lang.t("Google Drive failed: ", "গুগল ড্রাইভে সমস্যা: ") + e.getMessage(), Ui.WARN);
}

// ---------------------------------------------------------------- নেটওয়ার্ক

private HttpURLConnection open(String method, String url, byte[] json, String uploadType) throws Exception {
for (int attempt = 0; ; attempt++) {
HttpURLConnection c = (HttpURLConnection) new URL(url).openConnection();
c.setConnectTimeout(30000);
c.setReadTimeout(60000);
if ("PATCH".equals(method)) {   // HttpURLConnection সরাসরি PATCH পারে না
c.setRequestMethod("POST");
c.setRequestProperty("X-HTTP-Method-Override", "PATCH");
} else {
c.setRequestMethod(method);
}
c.setRequestProperty("Authorization", "Bearer " + token);
if (uploadType != null) {
c.setRequestProperty("X-Upload-Content-Type", uploadType);
}
if (json != null) {
c.setDoOutput(true);
c.setRequestProperty("Content-Type", "application/json; charset=UTF-8");
try (OutputStream os = c.getOutputStream()) {
os.write(json);
}
}
int code = c.getResponseCode();
if (code < 300) {
return c;
}
if (code == 401 && attempt == 0) {   // পুরোনো টোকেন: নতুন টোকেন নিয়ে আবার
AccountManager am = AccountManager.get(act);
am.invalidateAuthToken("com.google", token);
token = am.blockingGetAuthToken(account, SCOPE, true);
continue;
}
String why = "";
try {
why = new JSONObject(text(c.getErrorStream())).getJSONObject("error").getString("message");
} catch (Exception ignored) {
// বার্তা না থাকলে শুধু কোড
}
throw new IOException(code + " " + why);
}
}

private static String text(InputStream in) throws IOException {
try (InputStream i = in) {
java.io.ByteArrayOutputStream o = new java.io.ByteArrayOutputStream();
byte[] buf = new byte[8192];
int r;
while ((r = i.read(buf)) > 0) {
o.write(buf, 0, r);
}
return o.toString("UTF-8");
}
}

private ArrayList<Node> query(String q) throws Exception {
ArrayList<Node> r = new ArrayList<Node>();
String page = "";
do {
String url = API + "?pageSize=1000&orderBy=folder,name_natural"
+ "&fields=nextPageToken,files(id,name,mimeType,size,appProperties)"
+ "&q=" + URLEncoder.encode(q, "UTF-8")
+ (page.isEmpty() ? "" : "&pageToken=" + URLEncoder.encode(page, "UTF-8"));
JSONObject o = new JSONObject(text(open("GET", url, null, null).getInputStream()));
JSONArray a = o.getJSONArray("files");
for (int i = 0; i < a.length(); i++) {
JSONObject f = a.getJSONObject(i);
Node n = new Node();
n.id = f.getString("id");
n.name = f.getString("name");
n.size = f.optLong("size", 0);
n.dir = DIR.equals(f.getString("mimeType"));
JSONObject props = f.optJSONObject("appProperties");
n.appFolder = props != null && "folder".equals(props.optString("kind"));
n.ord = props == null ? -1 : props.optInt("ord", -1);
r.add(n);
}
page = o.optString("nextPageToken");
} while (!page.isEmpty());
return r;
}

private ArrayList<Node> children(String id) throws Exception {
return query("'" + id + "' in parents and trashed=false and (mimeType='" + DIR
+ "' or mimeType='application/pdf')");
}

private Node findRoot() throws Exception {
ArrayList<Node> r = query("name='Books' and mimeType='" + DIR + "' and 'root' in parents and trashed=false");
return r.isEmpty() ? null : r.get(0);
}

private Node makeDir(String name, String parent, boolean appFolder, int ord) throws Exception {
JSONObject m = new JSONObject().put("name", name).put("mimeType", DIR)
.put("parents", new JSONArray().put(parent));
JSONObject props = new JSONObject();
if (appFolder) {
props.put("kind", "folder");
}
if (ord >= 0) {
props.put("ord", String.valueOf(ord));
}
m.put("appProperties", props);
Node n = new Node();
n.id = new JSONObject(text(open("POST", API, m.toString().getBytes("UTF-8"), null).getInputStream()))
.getString("id");
madeIds.add(n.id);
n.name = name;
n.dir = true;
n.appFolder = appFolder;
n.ord = ord;
return n;
}

/** ড্রাইভে আগে থেকে থাকা ফোল্ডার বা বইয়ের ক্রম বদলে থাকলে হালনাগাদ করে। */
private void saveOrd(Node n, int ord) throws Exception {
if (ord < 0 || n.ord == ord || n.id == null) {
return;
}
JSONObject m = new JSONObject().put("appProperties", new JSONObject().put("ord", String.valueOf(ord)));
text(open("PATCH", API + "/" + n.id, m.toString().getBytes("UTF-8"), null).getInputStream());
oldOrds.add(new Object[]{n.id, n.ord});
n.ord = ord;
}

// ---------------------------------------------------------------- নির্দেশনা-ফাইল

private ArrayList<Node> infoFiles(String dir) throws Exception {
ArrayList<Node> r = new ArrayList<Node>();
for (Node n : query("'" + dir + "' in parents and trashed=false and name contains 'bookshelf-info'")) {
if (!n.dir && FolderPlan.isInfo(n.name)) {
r.add(n);
}
}
return r;
}

private FolderPlan.Info readInfo(String fileId) throws Exception {
return FolderPlan.parse(text(open("GET", API + "/" + fileId + "?alt=media", null, null).getInputStream()));
}

/** dir ফোল্ডারে নির্দেশনা-ফাইল লেখে; আগে থেকে থাকলে পুরোনো বইয়ের তালিকাসহ হালনাগাদ করে। */
private void writeInfo(String dir, FolderPlan.Info now) throws Exception {
ArrayList<Node> old = infoFiles(dir);
String session;
if (old.isEmpty()) {
JSONObject m = new JSONObject().put("name", FolderPlan.INFO).put("parents", new JSONArray().put(dir));
session = open("POST", "https://www.googleapis.com/upload/drive/v3/files?uploadType=resumable",
m.toString().getBytes("UTF-8"), "text/plain").getHeaderField("Location");
} else {
FolderPlan.Info was = readInfo(old.get(0).id);
was.titles.putAll(now.titles);
was.ords.putAll(now.ords);
now.titles.putAll(was.titles);
now.ords.putAll(was.ords);
session = open("PATCH", "https://www.googleapis.com/upload/drive/v3/files/" + old.get(0).id
+ "?uploadType=resumable", "{}".getBytes("UTF-8"), "text/plain").getHeaderField("Location");
}
byte[] data = FolderPlan.write(now).getBytes("UTF-8");
HttpURLConnection c = (HttpURLConnection) new URL(session).openConnection();
c.setConnectTimeout(30000);
c.setReadTimeout(60000);
c.setRequestMethod("PUT");
c.setDoOutput(true);
c.setRequestProperty("Content-Type", "text/plain; charset=UTF-8");
c.setFixedLengthStreamingMode(data.length);
try (OutputStream out = c.getOutputStream()) {
out.write(data);
}
if (c.getResponseCode() >= 300) {
throw new IOException("upload " + c.getResponseCode());
}
String id = new JSONObject(text(c.getInputStream())).getString("id");
if (old.isEmpty()) {
madeIds.add(id);
}
}

private interface Percent {
void at(int pct);
}

private static void pipe(InputStream in, OutputStream out, long total, Percent p) throws IOException {
byte[] buf = new byte[256 * 1024];
long n = 0;
int last = -1;
int r;
while ((r = in.read(buf)) > 0) {
out.write(buf, 0, r);
n += r;
int pct = total > 0 ? (int) Math.min(100, n * 100 / total) : 0;
if (pct != last) {
last = pct;
p.at(pct);
}
}
}

/** UI থ্রেডে কাজটি চালিয়ে শেষ হওয়া পর্যন্ত অপেক্ষা করে (Store শুধু UI থ্রেডে বদলায়)। */
private void ui(Runnable r) throws InterruptedException {
java.util.concurrent.CountDownLatch l = new java.util.concurrent.CountDownLatch(1);
act.runOnUiThread(() -> {
try {
r.run();
} finally {
l.countDown();
}
});
l.await();
}

private void screenOn(boolean on) {
if (on) {
act.getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
} else {
act.getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
}
}

private void report(int ok, int skip, int bad, String error, boolean sent) {
String m = sent
? Lang.t(Palette.bn(ok) + " sent to Drive.", Palette.bn(ok) + " টি বই ড্রাইভে গেছে।")
: Lang.t(Palette.bn(ok) + " added from Drive.", Palette.bn(ok) + " টি বই যোগ হয়েছে।");
if (skip > 0) {
m += " " + Lang.t(Palette.bn(skip) + " already there.", Palette.bn(skip) + " টি আগে থেকেই আছে।");
}
if (bad > 0) {
m += " " + Lang.t(Palette.bn(bad) + " failed.", Palette.bn(bad) + " টি হয়নি।");
}
if (error != null) {
m += " " + error;
}
Jobs.result(m, bad > 0 || error != null ? Ui.WARN : Ui.OK);
}

// ---------------------------------------------------------------- এক্সপোর্ট

void upload(final ArrayList<Store.Book> books, final Runnable finished) {
final Ui.Prog pd = Ui.job(act, pal, Lang.t("Exporting to Drive", "ড্রাইভে এক্সপোর্ট হচ্ছে"));
screenOn(true);
madeIds.clear();
oldOrds.clear();
// Store-এর তথ্য UI থ্রেডেই পড়ে রাখা
final ArrayList<ArrayList<String[]>> paths = new ArrayList<ArrayList<String[]>>();
for (Store.Book b : books) {
paths.add(Placer.stepsOf(store, b));
}
final ArrayList<Integer> ords = new ArrayList<Integer>();
for (Store.Book b : books) {
ords.add(b.ord);
}
new Thread(() -> {
int ok = 0;
int skip = 0;
int bad = 0;
String error = null;
try {
Node top = findRoot();
if (top == null) {
top = makeDir("Books", "root", false, -1);
}
HashMap<String, ArrayList<Node>> cache = new HashMap<String, ArrayList<Node>>();
// কোন ফোল্ডারে কী গেল: নির্দেশনা-ফাইল লেখার জন্য
LinkedHashMap<String, FolderPlan.Info> notes = new LinkedHashMap<String, FolderPlan.Info>();
FolderPlan.Info rootNote = new FolderPlan.Info();
rootNote.kind = "root";
notes.put(top.id, rootNote);
long sum = 0;
for (Store.Book x : books) {
    sum += new java.io.File(x.file).length();
}
pd.plan(act, "driveUp", sum);
for (int i = 0; i < books.size(); i++) {
pd.check();
final Store.Book b = books.get(i);
final String label = "(" + Palette.bn(i + 1) + "/" + Palette.bn(books.size()) + ") " + b.title;
final int at = i;
act.runOnUiThread(() -> {
pd.item(at, books.size());
pd.set(label, 0);
});
try {
String parent = top.id;
for (String[] step : paths.get(i)) {
ArrayList<Node> kids = cache.get(parent);
if (kids == null) {
kids = children(parent);
cache.put(parent, kids);
}
boolean isFolder = "folder".equals(step[1]);
Node next = null;
for (Node k : kids) {
if (k.dir && k.appFolder == isFolder && k.name.equals(step[0])) {
next = k;
break;
}
}
if (next == null) {
next = makeDir(step[0], parent, isFolder, Integer.parseInt(step[2]));
kids.add(next);
} else {
saveOrd(next, Integer.parseInt(step[2]));
}
parent = next.id;
FolderPlan.Info note = new FolderPlan.Info();
note.kind = isFolder ? "folder" : "category";
note.name = step[0];
note.ord = Integer.parseInt(step[2]);
if (notes.get(parent) != null) {
note.titles.putAll(notes.get(parent).titles);
note.ords.putAll(notes.get(parent).ords);
}
notes.put(parent, note);
}
ArrayList<Node> kids = cache.get(parent);
if (kids == null) {
kids = children(parent);
cache.put(parent, kids);
}
String name = b.title.toLowerCase().endsWith(".pdf") ? b.title : b.title + ".pdf";
notes.get(parent).titles.put(name, b.title);
notes.get(parent).ords.put(name, ords.get(i));
Node same = null;
for (Node k : kids) {
if (!k.dir && k.name.equals(name)) {
same = k;
}
}
if (same != null) {
saveOrd(same, ords.get(i));
skip++;
continue;
}
send(new File(b.file), name, parent, ords.get(i), pct -> {
if (pct < 100) {
pd.check();
}
act.runOnUiThread(() -> pd.set(label, pct));
});
Node added = new Node();
added.name = name;
kids.add(added);
ok++;
} catch (Exception e) {
bad++;
error = e.getMessage();
}
}
if (!pd.cancel.get()) {
for (java.util.Map.Entry<String, FolderPlan.Info> n : notes.entrySet()) {
try {
writeInfo(n.getKey(), n.getValue());
} catch (Exception e) {
error = Lang.t("Folder info was not saved: ", "ফোল্ডারের তথ্য-ফাইল সেভ হয়নি: ") + e.getMessage();
}
}
}
} catch (Exception e) {
bad = books.size();
error = e.getMessage();
}
final int o = ok;
final int s = skip;
final int f = bad;
final String er = error;
act.runOnUiThread(() -> {
if (pd.cancel.get()) {
new Thread(() -> {
final int left = undoUpload();
act.runOnUiThread(() -> cancelled(pd, left));
}).start();
return;
}
screenOn(false);
pd.dismiss();
report(o, s, f, er, true);
finished.run();
});
}).start();
}

/** এই এক্সপোর্টে ড্রাইভে যা তৈরি বা বদল হয়েছে তা ফিরিয়ে দেয়; যা পারা যায়নি তার সংখ্যা ফেরত। */
private int undoUpload() {
int left = 0;
for (Object[] o : oldOrds) {
try {
int ord = (Integer) o[1];
JSONObject m = new JSONObject().put("appProperties",
new JSONObject().put("ord", ord < 0 ? JSONObject.NULL : String.valueOf(ord)));
text(open("PATCH", API + "/" + o[0], m.toString().getBytes("UTF-8"), null).getInputStream());
} catch (Exception e) {
left++;
}
}
for (int i = madeIds.size() - 1; i >= 0; i--) {
try {
open("DELETE", API + "/" + madeIds.get(i), null, null).disconnect();
} catch (Exception e) {
left++;
}
}
return left;
}
private void cancelled(Ui.Prog pd, int left) {
screenOn(false);
pd.dismiss();
Jobs.result(left == 0 ? Lang.t("Cancelled.", "বাতিল করা হয়েছে।")
: Lang.t("Cancelled, but some items could not be removed from Drive.", "বাতিল হয়েছে, তবে ড্রাইভ থেকে কিছু জিনিস সরানো যায়নি।"),
left == 0 ? Ui.OK : Ui.WARN);
}
private void send(File file, String name, String parent, int ord, Percent p) throws Exception {
if (!file.exists()) {
throw new IOException("file not found");
}
JSONObject m = new JSONObject().put("name", name).put("parents", new JSONArray().put(parent))
.put("appProperties", new JSONObject().put("ord", String.valueOf(ord)));
String session = open("POST", "https://www.googleapis.com/upload/drive/v3/files?uploadType=resumable",
m.toString().getBytes("UTF-8"), "application/pdf").getHeaderField("Location");
HttpURLConnection c = (HttpURLConnection) new URL(session).openConnection();
c.setConnectTimeout(30000);
c.setReadTimeout(60000);
c.setRequestMethod("PUT");
c.setDoOutput(true);
c.setRequestProperty("Content-Type", "application/pdf");
c.setFixedLengthStreamingMode(file.length());
try (InputStream in = new FileInputStream(file); OutputStream out = c.getOutputStream()) {
pipe(in, out, file.length(), p);
}
if (c.getResponseCode() >= 300) {
throw new IOException("upload " + c.getResponseCode());
}
madeIds.add(new JSONObject(text(c.getInputStream())).getString("id"));
}

// ---------------------------------------------------------------- বাছাইয়ের পাতা

void browse() {
stack.clear();
sel.clear();
root = null;
LinearLayout page = new LinearLayout(act);
page.setOrientation(LinearLayout.VERTICAL);
page.setBackgroundColor(pal.bg);
page.setFitsSystemWindows(true);

LinearLayout bar = new LinearLayout(act);
bar.setGravity(Gravity.CENTER_VERTICAL);
bar.setPadding(dp(12), dp(12), dp(12), dp(8));
bar.addView(pal.iconButton(act, IconView.BACK, Lang.t("Back", "ফিরে যান"), v -> back()),
new LinearLayout.LayoutParams(dp(40), dp(40)));
head = Palette.tv(act, "Books", 20, pal.title, true);
head.setPadding(dp(12), 0, dp(8), 0);
bar.addView(head, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
all = Ui.button(act, pal, Lang.t("Select All", "সব বাছুন"), 0);
all.setOnClickListener(v -> {
boolean every = allPicked();
for (Node n : shown) {
if (every) {
sel.remove(n.id);
} else {
sel.put(n.id, n);
}
}
draw();
});
bar.addView(all);
page.addView(bar);

ScrollView sv = new ScrollView(act);
list = new LinearLayout(act);
list.setOrientation(LinearLayout.VERTICAL);
list.setPadding(dp(16), dp(8), dp(16), dp(16));
sv.addView(list);
page.addView(sv, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));

done = Ui.button(act, pal, Lang.t("Done", "ডান"), 1);
done.setOnClickListener(v -> {
if (sel.isEmpty()) {
Ui.toast(act, pal, Lang.t("Select books first", "আগে বই বাছুন"), Ui.INFO);
return;
}
browser.dismiss();
download(new ArrayList<Node>(sel.values()));
});
LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
ViewGroup.LayoutParams.WRAP_CONTENT);
lp.setMargins(dp(16), dp(8), dp(16), dp(12));
page.addView(done, lp);

browser = new Dialog(act, android.R.style.Theme_Material_Light_NoActionBar);
browser.setContentView(page);
ReadMode.apply(browser.getContext(), browser.getWindow());
pal.applyWindow(act);
browser.getWindow().setStatusBarColor(pal.bg);
browser.getWindow().setNavigationBarColor(pal.bg);
if (!pal.dark) {
browser.getWindow().getDecorView().setSystemUiVisibility(
android.view.View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR
| android.view.View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR);
}
browser.setOnKeyListener((d, key, ev) -> {
if (key != KeyEvent.KEYCODE_BACK) {
return false;
}
if (ev.getAction() == KeyEvent.ACTION_UP) {
back();
}
return true;
});
browser.show();
load();
}

private void back() {
if (stack.isEmpty()) {
browser.dismiss();
} else {
stack.remove(stack.size() - 1);
load();
}
}

private void message(String s) {
list.removeAllViews();
TextView t = Palette.tv(act, s, 16, pal.sub, false);
t.setGravity(Gravity.CENTER);
t.setPadding(0, dp(60), 0, 0);
list.addView(t);
}

private void load() {
final int no = ++loadNo;
final ArrayList<Node> path = new ArrayList<Node>(stack);
head.setText(path.isEmpty() ? "Books" : path.get(path.size() - 1).name);
shown.clear();
list.removeAllViews();
list.addView(Ui.skeleton(act, pal));
new Thread(() -> {
ArrayList<Node> found = null;
String error = null;
try {
if (root == null) {
root = findRoot();
}
if (root == null) {
error = Lang.t("No \"Books\" folder in this Drive.", "এই ড্রাইভে \"Books\" ফোল্ডার নেই।");
} else {
found = children(path.isEmpty() ? root.id : path.get(path.size() - 1).id);
for (Node n : found) {
n.up = path;
}
}
} catch (Exception e) {
error = String.valueOf(e.getMessage());
}
final ArrayList<Node> f = found;
final String er = error;
act.runOnUiThread(() -> {
if (no != loadNo) {
return;
}
if (f == null) {
message(er);
} else {
shown.addAll(f);
draw();
Ui.fadeIn(list);
}
});
}).start();
}

private boolean allPicked() {
for (Node n : shown) {
if (!sel.containsKey(n.id)) {
return false;
}
}
return !shown.isEmpty();
}

private void draw() {
list.removeAllViews();
all.setText(allPicked() ? Lang.t("Deselect All", "সব বাদ দিন") : Lang.t("Select All", "সব বাছুন"));
done.setText(Lang.t("Done", "ডান") + (sel.isEmpty() ? "" : " (" + Palette.bn(sel.size()) + ")"));
if (shown.isEmpty()) {
message(Lang.t("Nothing here.", "এখানে কিছু নেই।"));
}
for (final Node n : shown) {
LinearLayout row = new LinearLayout(act);
row.setGravity(Gravity.CENTER_VERTICAL);
row.setPadding(dp(16), dp(14), dp(12), dp(14));
row.setBackground(pal.box(act, pal.card, pal.line, 14));
row.addView(new IconView(act, n.dir ? IconView.FOLDER : IconView.BOOK, pal.text),
new LinearLayout.LayoutParams(dp(22), dp(22)));
TextView t = Palette.tv(act, n.name, 16, pal.title, true);
t.setPadding(dp(12), 0, dp(8), 0);
row.addView(t, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
final boolean on = sel.containsKey(n.id);
FrameLayout mark = new FrameLayout(act);
android.graphics.drawable.GradientDrawable g = new android.graphics.drawable.GradientDrawable();
g.setShape(android.graphics.drawable.GradientDrawable.OVAL);
g.setColor(on ? 0xFFFFFFFF : 0);
g.setStroke(dp(on && !pal.dark ? 5 : 2), on ? pal.text : pal.muted);
mark.setBackground(g);
Runnable toggle = () -> {
if (sel.remove(n.id) == null) {
sel.put(n.id, n);
}
draw();
};
mark.setOnClickListener(v -> toggle.run());
row.addView(mark, new LinearLayout.LayoutParams(dp(20), dp(20)));
if (n.dir) {
TextView arrow = Palette.tv(act, "  ›", 20, pal.sub, false);
row.addView(arrow);
row.setOnClickListener(v -> {
stack.add(n);
load();
});
} else {
row.setOnClickListener(v -> toggle.run());
}
LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
ViewGroup.LayoutParams.WRAP_CONTENT);
lp.bottomMargin = dp(10);
list.addView(row, lp);
}
}

// ---------------------------------------------------------------- ইমপোর্ট

/** বাছা ফোল্ডারের ভিতরের সব PDF জড়ো করে। */
private void collect(Node n, LinkedHashMap<String, Node> out) throws Exception {
if (!n.dir) {
out.put(n.id, n);
return;
}
for (Node i : infoFiles(n.id)) {
FolderPlan.Info in = readInfo(i.id);
infos.put(n.id, in);
break;
}
ArrayList<Node> up = new ArrayList<Node>(n.up);
up.add(n);
for (Node k : children(n.id)) {
k.up = up;
collect(k, out);
}
}

/** ড্রাইভের পথকে ধাপে বদলায়; ড্রাইভের নিজের তথ্য না থাকলে নির্দেশনা-ফাইল থেকে নেয়। */
private ArrayList<String[]> steps(Node n) {
ArrayList<String[]> path = new ArrayList<String[]>();
for (Node d : n.up) {
FolderPlan.Info in = infos.get(d.id);
if (in != null && "root".equals(in.kind)) {
path.clear();
continue;
}
boolean folder = d.appFolder || (in != null && "folder".equals(in.kind));
String name = in != null && !in.name.isEmpty() && d.ord < 0 ? in.name : d.name;
int ord = d.ord >= 0 || in == null ? d.ord : in.ord;
path.add(new String[]{name, folder ? "folder" : "", String.valueOf(ord)});
}
if (path.isEmpty() || "folder".equals(path.get(0)[1])) {
path.add(0, new String[]{"Drive", "", "-1"});   // Books-এর সরাসরি ভিতরের বই
}
return path;
}

private void download(final ArrayList<Node> picked) {
final Ui.Prog pd = Ui.job(act, pal, Lang.t("Adding books", "বই যোগ হচ্ছে"));
screenOn(true);
final String before = store.snapshot();
placer = new Placer(store);
infos.clear();
final ArrayList<Store.Book> made = new ArrayList<Store.Book>();
     final Dup dup = new Dup(act, store, pd);
// শুধু ফাইল বাছা হলে (কোনো ফোল্ডার নয়) সেগুলো খোলা বিভাগ বা ফোল্ডারেই যায়
boolean onlyFiles = true;
for (Node n : picked) {
onlyFiles &= !n.dir;
}
final boolean here = onlyFiles && toCat != null && store.cat(toCat) != null;
Store.Folder open = here && toFolder != null ? store.folder(toFolder) : null;
final String[] current = here ? new String[]{toCat, open != null && open.cat.equals(toCat) ? open.id : ""} : null;
new Thread(() -> {
int ok = 0;
int skip = 0;
int bad = 0;
String error = null;
try {
LinkedHashMap<String, Node> files = new LinkedHashMap<String, Node>();
for (Node n : picked) {
pd.check();
collect(n, files);
}
int i = 0;
long sum = 0;
for (Node x : files.values()) {
    sum += x.size;
}
pd.plan(act, "driveDown", sum);
for (final Node n : files.values()) {
pd.check();
// বাছা বইয়ের ফোল্ডারগুলোর নির্দেশনা-ফাইল আগে পড়া না থাকলে পড়ে নেয়
for (Node d : n.up) {
if (!infos.containsKey(d.id)) {
infos.put(d.id, null);
for (Node x : infoFiles(d.id)) {
infos.put(d.id, readInfo(x.id));
break;
}
}
}
FolderPlan.Info own = n.up.isEmpty() ? null : infos.get(n.up.get(n.up.size() - 1).id);
final String title = own != null && own.titles.containsKey(n.name) ? own.titles.get(n.name)
: n.name.toLowerCase().endsWith(".pdf") ? n.name.substring(0, n.name.length() - 4) : n.name;
final String label = "(" + Palette.bn(++i) + "/" + Palette.bn(files.size()) + ") " + title;
final boolean[] have = {false};
final Store.Book[] old = {null};
final int fileNo = i - 1;
ui(() -> {
pd.item(fileNo, files.size());
            pd.set(label, 0);
String[] at = here ? current : placer.place(steps(n), false);
if (at != null) {
for (Store.Book b : store.books) {
if (!b.trashed && b.cat.equals(at[0]) && b.folder.equals(at[1]) && b.title.equals(title)) {
have[0] = true;
old[0] = b;
}
}
}
});
final int choice = have[0] ? dup.ask(title) : Dup.REPLACE;
if (choice == Dup.BOTH) {
    old[0] = null;
}
if (choice == Dup.SKIP) {
skip++;
continue;
}
final Store.Book b = store.newBook(title, "", "");
made.add(b);
File out = new File(b.file);
try {
HttpURLConnection c = open("GET", API + "/" + n.id + "?alt=media", null, null);
try (InputStream in = c.getInputStream(); OutputStream os = new FileOutputStream(out)) {
pipe(in, os, c.getContentLengthLong(),
pct -> {
pd.check();
act.runOnUiThread(() -> pd.set(label, pct * 15 / 100));
});
}
PageSizes.build(out, store.sizeFile(b.id),
pct -> act.runOnUiThread(() -> pd.set(label, 15 + pct * 5 / 100)));
PageCache.warm(out, store.pageDir(b.id), PageCache.width(act),
(d, total) -> act.runOnUiThread(
() -> pd.set(label, 20 + (int) (d * 80L / total))), pd.cancel);
pd.check();
ui(() -> {
if (pd.cancel.get()) {
return;
}
String[] at = here ? current : placer.place(steps(n), true);
b.cat = at[0];
b.folder = at[1];
ArrayList<Store.Book> one = new ArrayList<Store.Book>();
one.add(b);
store.addImported(one);
if (old[0] != null) {
dup.swap(old[0], b);
}
if (!here && n.ord >= 0) {
b.ord = n.ord;
store.save();
}
});
ok++;
} catch (Exception e) {
out.delete();
bad++;
error = e.getMessage();
}
}
ui(() -> placer.arrangeCats());
} catch (Exception e) {
error = String.valueOf(e.getMessage());
}
final int o = ok;
final int s = skip;
final int f = bad;
final String er = error;
act.runOnUiThread(() -> {
if (pd.cancel.get()) {
for (Store.Book b : made) {
store.deleteForever(b);
}
store.restoreSnapshot(before);
cancelled(pd, 0);
return;
}
     dup.finish();
screenOn(false);
pd.dismiss();
report(o, s, f, er, false);
});
}).start();
}

private int dp(int v) {
return Palette.dp(act, v);
}
}
BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/Updater.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import android.widget.TextView;
import org.json.JSONArray;
import org.json.JSONObject;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.util.Scanner;

/** GitHub Release থেকে অ্যাপ আপডেট করে। */
final class Updater {
private static final String REPO = "https://github.com/mamnun-rafi/Books";
private static boolean busy = false;

private static HttpURLConnection open(String url) throws Exception {
HttpURLConnection c = (HttpURLConnection) new URL(url).openConnection();
c.setConnectTimeout(15000);
c.setReadTimeout(30000);
c.setRequestProperty("User-Agent", "BookShelf");
if (c.getResponseCode() != 200) {
throw new java.io.IOException("HTTP " + c.getResponseCode());
}
return c;
}

/** নতুন ভার্সন থাকলে তার লিংক, না থাকলে null। API ব্যবহার করে না, তাই API-র সীমা লাগে না। */
private static String latest(Activity a) throws Exception {
HttpURLConnection c = (HttpURLConnection) new URL(REPO + "/releases/latest").openConnection();
c.setConnectTimeout(15000);
c.setReadTimeout(30000);
c.setInstanceFollowRedirects(false);
c.setRequestProperty("User-Agent", "BookShelf");
int status = c.getResponseCode();
String to = c.getHeaderField("Location");
c.disconnect();
String tag = to == null ? "" : to.substring(to.lastIndexOf('/') + 1);
if (!tag.matches("apk-[0-9]+")) {
throw new java.io.IOException("HTTP " + status);
}
int code = Integer.parseInt(tag.substring(4)) + 100;
int now = a.getPackageManager().getPackageInfo(a.getPackageName(), 0).versionCode;
return code > now ? REPO + "/releases/download/" + tag + "/app-release.apk" : null;
}

/** সেটিংসের Update সারির ডানে ছোট করে অবস্থা লেখে; কোনো মেসেজ দেখায় না। */
static void status(final Activity a, final TextView v) {
new Thread(() -> {
try {
final boolean newer = latest(a) != null;
a.runOnUiThread(() -> {
v.setTextSize(14);
v.setText((newer ? Lang.t("Update Available", "আপডেট আছে") : Lang.t("Up To Date", "আপ টু ডেট")) + "  ›");
});
} catch (Exception e) {
// ইন্টারনেট না থাকলে শুধু › থাকে
}
}).start();
}

static void check(final Activity a, final Palette p) {
if (busy) {
return;
}
busy = true;
Ui.toast(a, p, Lang.t("Checking for updates…", "আপডেট খোঁজা হচ্ছে…"), Ui.INFO);
new Thread(() -> {
try {
final long start = System.currentTimeMillis();
final String url = latest(a);
Thread.sleep(Math.max(0, 1200 - (System.currentTimeMillis() - start)));
final boolean newer = url != null;
a.runOnUiThread(() -> {
busy = false;
if (a.isFinishing()) {
return;
}
if (!newer) {
Ui.toast(a, p, Lang.t("Up To Date", "আপ টু ডেট"), Ui.OK);
return;
}
Ui.confirm(a, p, IconView.DOWNLOAD, Lang.t("Update Available", "নতুন আপডেট আছে"),
Lang.t("Do you want to update now?", "এখন আপডেট দেবেন?"),
Lang.t("Update", "আপডেট"), Lang.t("Cancel", "থাক"), false, () -> download(a, p, url));
});
} catch (Exception e) {
a.runOnUiThread(() -> {
busy = false;
Ui.toast(a, p, Lang.t("Could not check for updates. Check your internet.", "আপডেট খোঁজা যায়নি। ইন্টারনেট দেখুন।"), Ui.WARN);
});
}
}).start();
}

private static void download(final Activity a, final Palette p, final String url) {
busy = true;
final Ui.Prog pd = Ui.progress(a, p, Lang.t("Updating", "আপডেট হচ্ছে"));
pd.set(Lang.t("Updating…", "আপডেট হচ্ছে…"), 0);
new Thread(() -> {
File dir = new File(a.getFilesDir(), "boighor/update");
dir.mkdirs();
final File apk = new File(dir, "update.apk");
boolean ok = false;
try {
HttpURLConnection c = open(url);
long total = c.getContentLength(), got = 0;
int last = -1;
try (InputStream in = c.getInputStream(); FileOutputStream out = new FileOutputStream(apk)) {
byte[] buf = new byte[65536];
int n;
while (!pd.cancel.get() && (n = in.read(buf)) > 0) {
out.write(buf, 0, n);
got += n;
final int pc = total > 0 ? (int) (got * 100 / total) : 0;
if (pc != last) {
last = pc;
a.runOnUiThread(() -> pd.set(Lang.t("Updating…", "আপডেট হচ্ছে…"), pc));
}
}
}
ok = !pd.cancel.get() && (total <= 0 || got == total);
} catch (Exception e) {
ok = false;
}
final boolean done = ok;
a.runOnUiThread(() -> {
busy = false;
pd.dismiss();
if (a.isFinishing()) {
return;
}
if (done) {
askInstall(a, p, apk);
} else {
apk.delete();
if (!pd.cancel.get()) {
Ui.toast(a, p, Lang.t("Update failed.", "আপডেট হয়নি।"), Ui.WARN);
}
}
});
}).start();
}

private static void askInstall(final Activity a, final Palette p, final File apk) {
Ui.confirm(a, p, IconView.CHECK, Lang.t("Update Ready", "আপডেট প্রস্তুত"),
Lang.t("Tap Install to finish.", "শেষ করতে ইনস্টল চাপুন।"),
Lang.t("Install", "ইনস্টল"), Lang.t("Cancel", "থাক"), false, () -> {
if (Build.VERSION.SDK_INT >= 26 && !a.getPackageManager().canRequestPackageInstalls()) {
askInstall(a, p, apk);   // অনুমতি দিয়ে ফিরে এলে আবার Install চাপা যাবে
a.startActivity(new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:" + a.getPackageName())));
return;
}
Intent it = new Intent(Intent.ACTION_VIEW);
it.setDataAndType(ShareProvider.uriFor(apk, "update.apk"), "application/vnd.android.package-archive");
it.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
a.startActivity(it);
});
}
}
BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/ShareProvider.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.content.ContentProvider;
import android.content.ContentValues;
import android.database.Cursor;
import android.database.MatrixCursor;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
import android.provider.OpenableColumns;
import android.webkit.MimeTypeMap;

import java.io.File;
import java.io.FileNotFoundException;

/**
* শেয়ারের সময় বইয়ের আসল ফাইলটি (একটুও না বদলে, কোনো কমপ্রেস ছাড়া) অন্য অ্যাপকে পড়তে দেয়।
* শুধু অ্যাপের নিজের বইয়ের ফোল্ডারের ফাইল দেওয়া হয়।
*/
public class ShareProvider extends ContentProvider {
static final String AUTH = "com.boighor.app.share";

static Uri uriFor(File f, String name) {
return new Uri.Builder().scheme("content").authority(AUTH)
.appendPath(name).appendQueryParameter("p", f.getAbsolutePath()).build();
}

private File fileOf(Uri u) throws FileNotFoundException {
try {
String p = u.getQueryParameter("p");
if (p == null) {
throw new FileNotFoundException();
}
File f = new File(p).getCanonicalFile();
File root = new File(getContext().getFilesDir(), "boighor").getCanonicalFile();
if (!f.getPath().startsWith(root.getPath() + File.separator) || !f.isFile()) {
throw new FileNotFoundException();
}
return f;
} catch (java.io.IOException e) {
throw new FileNotFoundException();
}
}

@Override
public boolean onCreate() {
return true;
}

@Override
public ParcelFileDescriptor openFile(Uri u, String mode) throws FileNotFoundException {
return ParcelFileDescriptor.open(fileOf(u), ParcelFileDescriptor.MODE_READ_ONLY);
}

@Override
public Cursor query(Uri u, String[] proj, String sel, String[] args, String sort) {
try {
File f = fileOf(u);
String[] cols = proj != null ? proj : new String[]{OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE};
Object[] row = new Object[cols.length];
for (int i = 0; i < cols.length; i++) {
if (OpenableColumns.DISPLAY_NAME.equals(cols[i])) {
row[i] = u.getLastPathSegment();
} else if (OpenableColumns.SIZE.equals(cols[i])) {
row[i] = f.length();
}
}
MatrixCursor c = new MatrixCursor(cols);
c.addRow(row);
return c;
} catch (FileNotFoundException e) {
return null;
}
}

@Override
public String getType(Uri u) {
String n = u.getLastPathSegment();
int dot = n == null ? -1 : n.lastIndexOf('.');
String m = dot < 0 ? null : MimeTypeMap.getSingleton().getMimeTypeFromExtension(n.substring(dot + 1).toLowerCase());
return m == null ? "application/octet-stream" : m;
}

@Override
public Uri insert(Uri u, ContentValues v) {
return null;
}

@Override
public int delete(Uri u, String s, String[] a) {
return 0;
}

@Override
public int update(Uri u, ContentValues v, String s, String[] a) {
return 0;
}
}
BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/Placer.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;

/** ড্রাইভ বা ফোল্ডার থেকে আনা পথ অনুযায়ী অ্যাপে বিভাগ ও ফোল্ডার খোঁজে/বানায়। শুধু UI থ্রেডে ডাকতে হবে। */
final class Placer {
    private final Store store;
    /** ইমপোর্টে নতুন তৈরি বিভাগ: id -> রাখা ক্রম। */
    private final HashMap<String, Integer> newCats = new HashMap<String, Integer>();

    Placer(Store s) {
        store = s;
    }

    /** ধাপ = {নাম, "" বা "folder", ক্রম}। ফেরত: {বিভাগের id, ফোল্ডারের id}; create=false হলে না থাকলে null। */
    String[] place(List<String[]> path, boolean create) {
        String cat = "";
        String folder = "";
        for (String[] step : path) {
            String name = step[0];
            if (folder.isEmpty() && !"folder".equals(step[1])) {
                String next = null;
                for (Store.Cat c : store.children(cat)) {
                    if (c.name.equals(name)) {
                        next = c.id;
                        break;
                    }
                }
                if (next == null) {
                    if (!create) {
                        return null;
                    }
                    next = store.addCat(name, cat).id;
                    int ord = Integer.parseInt(step[2]);
                    if (ord >= 0) {
                        newCats.put(next, ord);
                    }
                }
                cat = next;
            } else {
                String next = null;
                for (Store.Folder f : store.foldersIn(cat, folder)) {
                    if (f.name.equals(name)) {
                        next = f.id;
                        break;
                    }
                }
                if (next == null) {
                    if (!create) {
                        return null;
                    }
                    Store.Folder made = store.addFolder(name, cat, folder);
                    int ord = Integer.parseInt(step[2]);
                    if (ord >= 0) {
                        made.ord = ord;
                        store.save();
                    }
                    next = made.id;
                }
                folder = next;
            }
        }
        return new String[]{cat, folder};
    }

    /** নতুন আসা বিভাগগুলো আগের ক্রমে বসায়; পুরোনো বিভাগ নিজের জায়গার হিসাবেই থাকে। */
    void arrangeCats() {
        HashSet<String> parents = new HashSet<String>();
        for (String id : newCats.keySet()) {
            Store.Cat c = store.cat(id);
            if (c != null) {
                parents.add(c.parent);
            }
        }
        for (String parent : parents) {
            final ArrayList<Store.Cat> now = store.children(parent);
            ArrayList<Store.Cat> sorted = new ArrayList<Store.Cat>(now);
            Collections.sort(sorted, (x, y) -> Integer.compare(
                    newCats.containsKey(x.id) ? newCats.get(x.id) : now.indexOf(x),
                    newCats.containsKey(y.id) ? newCats.get(y.id) : now.indexOf(y)));
            ArrayList<String> ids = new ArrayList<String>();
            for (Store.Cat c : sorted) {
                ids.add(c.id);
            }
            store.reorderCats(ids);
        }
        newCats.clear();
    }

    /** অ্যাপের ভিতরে একটি বইয়ের পথ (বিভাগ › নেস্টেড বিভাগ › ফোল্ডার) ধাপ আকারে। */
    static ArrayList<String[]> stepsOf(Store store, Store.Book b) {
        ArrayList<String[]> p = new ArrayList<String[]>();
        if (store.cat(b.cat) != null) {
            for (Store.Cat c : store.path(b.cat)) {
                int at = 0;
                for (Store.Cat s : store.children(c.parent)) {
                    if (s == c) {
                        break;
                    }
                    at++;
                }
                p.add(new String[]{c.name, "", String.valueOf(at)});
            }
        }
        if (store.folder(b.folder) != null) {
            for (Store.Folder f : store.folderPath(b.folder)) {
                p.add(new String[]{f.name, "folder", String.valueOf(f.ord)});
            }
        }
        return p;
    }
}
BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/Jobs.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.app.Activity;
import android.app.Application;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.Notification;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Bundle;

import java.util.ArrayList;
import java.util.function.Consumer;

/**
 * লম্বা কাজ (বই যোগ, এক্সপোর্ট, ড্রাইভ) অ্যাপ থেকে বের হলেও চালু রাখে।
 * কাজ চলার সময় JobService নোটিফিকেশনে অগ্রগতি দেখায়; ফিরে এলে অগ্রগতির বাক্স আবার দেখা যায়।
 * সব মেথড UI থ্রেড থেকে ডাকতে হবে।
 */
final class Jobs {
    static final String CHANNEL = "jobs";
    static final int ID_PROGRESS = 41;
    private static final int ID_DONE = 42;
    static final int REQ_NOTIFY = 78;

    static final ArrayList<Ui.Prog> running = new ArrayList<Ui.Prog>();
    static Activity current;                 // এখন পর্দায় থাকা পাতা (না থাকলে null)
    static Context app;
    private static boolean watching = false;
    private static final ArrayList<Consumer<Activity>> waiting = new ArrayList<Consumer<Activity>>();

    private Jobs() {
    }

    static boolean active() {
        return !running.isEmpty();
    }

    static void begin(Activity a, Ui.Prog pg) {
        app = a.getApplicationContext();
        current = a;
        watch(a.getApplication());
        running.add(pg);
        channel(app);
        try {
            app.startForegroundService(new Intent(app, JobService.class));
        } catch (RuntimeException e) {
            // সার্ভিস চালু না হলেও কাজ চলবে
        }
        if (Build.VERSION.SDK_INT >= 33
                && a.checkSelfPermission("android.permission.POST_NOTIFICATIONS") != PackageManager.PERMISSION_GRANTED) {
            a.requestPermissions(new String[]{"android.permission.POST_NOTIFICATIONS"}, REQ_NOTIFY);
        }
    }

    static void end(Ui.Prog pg) {
        if (running.remove(pg)) {
            if (running.isEmpty()) {
                JobService.finish();
            } else {
                JobService.update();
            }
        }
    }

    /** কাজ শেষের বার্তা: অ্যাপ সামনে থাকলে সঙ্গে সঙ্গে; নইলে নোটিফিকেশন, আর ফিরে এলে বার্তা। */
    static void result(final String msg, final int type) {
        whenVisible(a -> {
            if (a instanceof MainActivity) {
                ((MainActivity) a).refresh();
            }
            Ui.toast(a, Palette.load(a), msg, type);
        });
        if (current == null && app != null) {
            channel(app);
            notifications().notify(ID_DONE, note(app, Lang.t("Book Shelf: finished", "বুক সেলফ: কাজ শেষ"), msg, -1));
        }
    }

    static void whenVisible(Consumer<Activity> r) {
        if (current != null) {
            r.accept(current);
        } else {
            waiting.add(r);
        }
    }

    private static NotificationManager notifications() {
        return (NotificationManager) app.getSystemService(Context.NOTIFICATION_SERVICE);
    }

    private static void channel(Context c) {
        NotificationChannel ch = new NotificationChannel(CHANNEL,
                Lang.t("File progress", "ফাইলের অগ্রগতি"), NotificationManager.IMPORTANCE_LOW);
        ((NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE)).createNotificationChannel(ch);
    }

    /** percent < 0 হলে অগ্রগতির দাগ থাকে না। */
    static Notification note(Context c, String title, String text, int percent) {
        Notification.Builder b = new Notification.Builder(c, CHANNEL)
                .setSmallIcon(android.R.drawable.stat_sys_download)
                .setContentTitle(title)
                .setContentText(text)
                .setOnlyAlertOnce(true);
        Intent open = c.getPackageManager().getLaunchIntentForPackage(c.getPackageName());
        if (open != null) {
            b.setContentIntent(PendingIntent.getActivity(c, 0, open, PendingIntent.FLAG_IMMUTABLE));
        }
        if (percent >= 0) {
            b.setProgress(100, percent, false).setOngoing(true);
        } else {
            b.setAutoCancel(true).setSmallIcon(android.R.drawable.stat_sys_download_done);
        }
        return b.build();
    }

    private static void watch(Application ap) {
        if (watching) {
            return;
        }
        watching = true;
        ap.registerActivityLifecycleCallbacks(new Application.ActivityLifecycleCallbacks() {
            @Override
            public void onActivityResumed(Activity a) {
                current = a;
                for (Ui.Prog p : new ArrayList<Ui.Prog>(running)) {
                    p.attach(a);
                }
                // পাতার নিজের onResume শেষ হওয়ার পরে বার্তা দেখানো হয়
                a.getWindow().getDecorView().post(() -> {
                    if (current != a) {
                        return;
                    }
                    ArrayList<Consumer<Activity>> now = new ArrayList<Consumer<Activity>>(waiting);
                    waiting.clear();
                    for (Consumer<Activity> r : now) {
                        r.accept(a);
                    }
                });
            }

            @Override
            public void onActivityPaused(Activity a) {
                if (current == a) {
                    current = null;
                }
            }

            @Override
            public void onActivityDestroyed(Activity a) {
                for (Ui.Prog p : running) {
                    p.detach(a);
                }
            }

            @Override
            public void onActivityCreated(Activity a, Bundle s) {
            }

            @Override
            public void onActivityStarted(Activity a) {
            }

            @Override
            public void onActivityStopped(Activity a) {
            }

            @Override
            public void onActivitySaveInstanceState(Activity a, Bundle s) {
            }
        });
    }
}
BOOKSHELF_EOF
cat > app/src/main/java/com/boighor/app/JobService.java <<'BOOKSHELF_EOF'
package com.boighor.app;

import android.app.NotificationManager;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.os.Build;
import android.os.IBinder;
import android.os.PowerManager;

/** কাজ চলার সময় অ্যাপকে ব্যাকগ্রাউন্ডে বাঁচিয়ে রাখে আর নোটিফিকেশনে অগ্রগতি দেখায়। */
public class JobService extends Service {
    private static JobService self;
    private PowerManager.WakeLock lock;

    @Override
    public int onStartCommand(Intent i, int flags, int startId) {
        self = this;
        // startForegroundService-এর পরে এটি ডাকতেই হয়, কাজ আগেই শেষ হয়ে গেলেও
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(Jobs.ID_PROGRESS, current(), ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC);
        } else {
            startForeground(Jobs.ID_PROGRESS, current());
        }
        if (!Jobs.active()) {
            finish();
        } else if (lock == null) {
            lock = ((PowerManager) getSystemService(Context.POWER_SERVICE))
                    .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "bookshelf:jobs");
            lock.setReferenceCounted(false);
            lock.acquire(6 * 60 * 60 * 1000L);
        }
        return START_NOT_STICKY;
    }

    private android.app.Notification current() {
        if (!Jobs.active()) {
            return Jobs.note(this, Lang.t("Book Shelf", "বুক সেলফ"), "", 0);
        }
        Ui.Prog p = Jobs.running.get(Jobs.running.size() - 1);
        return Jobs.note(this, p.title, p.message, p.all);
    }

    static void update() {
        if (self != null && Jobs.active()) {
            ((NotificationManager) self.getSystemService(Context.NOTIFICATION_SERVICE))
                    .notify(Jobs.ID_PROGRESS, self.current());
        }
    }

    static void finish() {
        if (self != null) {
            self.stopForeground(true);
            self.stopSelf();
        }
    }

    @Override
    public void onDestroy() {
        if (lock != null && lock.isHeld()) {
            lock.release();
        }
        lock = null;
        if (self == this) {
            self = null;
        }
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent i) {
        return null;
    }
}
BOOKSHELF_EOF
exit 0
fi

# ================================ অংশ খ: আইকন, অ্যানিমেশন, থিম ================================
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
dot(c, 0f, 0f, 1.1f);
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
