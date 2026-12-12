// Renders one MindMate pose figure: a soft clay mannequin on a mat.
// Reads a scene on stdin, writes raw RGBA (straight alpha) on stdout.
//
// Scene lines:
//   size W H            output size in pixels
//   cam yaw pitch scale cx cy cz    orthographic camera around (cx,cy,cz)
//   cap ax ay az bx by bz ra rb     tapered capsule (body)
//   sph x y z r                     sphere (body)
//   mat x0 z0 x1 z1                 the mat on the floor (y = 0)
//
// Build: gcc -O3 -march=native -ffast-math -o render render.c -lm
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct { float x, y, z; } v3;
static v3 V(float x, float y, float z) { v3 r = {x, y, z}; return r; }
static v3 add(v3 a, v3 b) { return V(a.x + b.x, a.y + b.y, a.z + b.z); }
static v3 sub(v3 a, v3 b) { return V(a.x - b.x, a.y - b.y, a.z - b.z); }
static v3 mul(v3 a, float s) { return V(a.x * s, a.y * s, a.z * s); }
static float dot(v3 a, v3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static float len(v3 a) { return sqrtf(dot(a, a)); }
static v3 norm(v3 a) { return mul(a, 1.0f / (len(a) + 1e-9f)); }
static v3 cross(v3 a, v3 b) {
  return V(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x);
}

typedef struct { v3 a, b; float ra, rb; } Prim;
static Prim P[64];
static int np = 0;
static float mx0, mz0, mx1, mz1;
static int has_mat = 0;
static v3 bmin, bmax;  // body bounds

// Round cone (tapered capsule) distance, after Inigo Quilez.
static float sd_cap(v3 p, Prim *c) {
  v3 ba = sub(c->b, c->a), pa = sub(p, c->a);
  float l2 = dot(ba, ba);
  if (l2 < 1e-8f) return len(pa) - c->ra;
  float rr = c->ra - c->rb, a2 = l2 - rr * rr, il2 = 1.0f / l2;
  v3 xv = sub(mul(pa, l2), mul(ba, dot(pa, ba)));
  float y = dot(pa, ba), z = y - l2;
  float x2 = dot(xv, xv), y2 = y * y * l2, z2 = z * z * l2;
  float k = (rr > 0 ? 1.f : -1.f) * rr * rr * x2;
  if ((z > 0 ? 1.f : -1.f) * a2 * z2 > k) return sqrtf(x2 + z2) * il2 - c->rb;
  if ((y > 0 ? 1.f : -1.f) * a2 * y2 < k) return sqrtf(x2 + y2) * il2 - c->ra;
  return (sqrtf(x2 * a2 * il2) + y * rr) * il2 - c->ra;
}

static float smin(float a, float b, float k) {
  float h = fmaxf(k - fabsf(a - b), 0.0f) / k;
  return fminf(a, b) - h * h * k * 0.25f;
}

static float body(v3 p) {
  // Cheap bound: skip the body far from its box.
  float dx = fmaxf(fmaxf(bmin.x - p.x, p.x - bmax.x), 0);
  float dy = fmaxf(fmaxf(bmin.y - p.y, p.y - bmax.y), 0);
  float dz = fmaxf(fmaxf(bmin.z - p.z, p.z - bmax.z), 0);
  float db = sqrtf(dx * dx + dy * dy + dz * dz);
  if (db > 0.2f) return db;
  float d = 1e9f;
  for (int i = 0; i < np; i++) d = smin(d, sd_cap(p, &P[i]), 0.035f);
  return d;
}

static float mat_sd(v3 p) {
  if (!has_mat) return 1e9f;
  float cx = (mx0 + mx1) / 2, cz = (mz0 + mz1) / 2;
  float hx = (mx1 - mx0) / 2 - 0.02f, hz = (mz1 - mz0) / 2 - 0.02f;
  float qx = fabsf(p.x - cx) - hx, qy = fabsf(p.y + 0.006f) - 0.006f,
        qz = fabsf(p.z - cz) - hz;
  float ox = fmaxf(qx, 0), oy = fmaxf(qy, 0), oz = fmaxf(qz, 0);
  return sqrtf(ox * ox + oy * oy + oz * oz) +
         fminf(fmaxf(qx, fmaxf(qy, qz)), 0) - 0.02f;
}

static float scene(v3 p, int *id) {
  float b = body(p), m = mat_sd(p);
  *id = b < m ? 1 : 2;
  return fminf(b, m);
}

static v3 normal(v3 p) {
  int id;
  const float e = 0.0015f;
  return norm(V(scene(add(p, V(e, 0, 0)), &id) - scene(sub(p, V(e, 0, 0)), &id),
                scene(add(p, V(0, e, 0)), &id) - scene(sub(p, V(0, e, 0)), &id),
                scene(add(p, V(0, 0, e)), &id) - scene(sub(p, V(0, 0, e)), &id)));
}

static float shadow(v3 ro, v3 rd) {
  float res = 1.0f, t = 0.02f;
  for (int i = 0; i < 48 && t < 3.0f; i++) {
    float h = body(add(ro, mul(rd, t)));
    res = fminf(res, 10.0f * h / t);
    if (res < 0.002f) return 0;
    t += fminf(fmaxf(h, 0.01f), 0.15f);
  }
  return fmaxf(res, 0);
}

static float ao(v3 p, v3 n) {
  float occ = 0, sca = 1;
  for (int i = 1; i <= 5; i++) {
    float h = 0.025f * i;
    int id;
    float d = scene(add(p, mul(n, h)), &id);
    occ += (h - d) * sca;
    sca *= 0.75f;
  }
  return fminf(fmaxf(1 - 4.0f * occ, 0), 1);
}

int main(void) {
  int W = 400, H = 400;
  float yaw = 30, pitch = 15, scale = 2.2f;
  v3 c = V(0, 0.6f, 0);
  char kw[16];
  bmin = V(1e9, 1e9, 1e9);
  bmax = V(-1e9, -1e9, -1e9);
  while (scanf("%15s", kw) == 1) {
    if (!strcmp(kw, "size")) scanf("%d %d", &W, &H);
    else if (!strcmp(kw, "cam"))
      scanf("%f %f %f %f %f %f", &yaw, &pitch, &scale, &c.x, &c.y, &c.z);
    else if (!strcmp(kw, "cap") || !strcmp(kw, "sph")) {
      Prim *q = &P[np++];
      if (kw[0] == 'c')
        scanf("%f %f %f %f %f %f %f %f", &q->a.x, &q->a.y, &q->a.z, &q->b.x,
              &q->b.y, &q->b.z, &q->ra, &q->rb);
      else {
        scanf("%f %f %f %f", &q->a.x, &q->a.y, &q->a.z, &q->ra);
        q->b = q->a;
        q->rb = q->ra;
      }
      float r = fmaxf(q->ra, q->rb);
      v3 lo = V(fminf(q->a.x, q->b.x) - r, fminf(q->a.y, q->b.y) - r,
                fminf(q->a.z, q->b.z) - r);
      v3 hi = V(fmaxf(q->a.x, q->b.x) + r, fmaxf(q->a.y, q->b.y) + r,
                fmaxf(q->a.z, q->b.z) + r);
      bmin = V(fminf(bmin.x, lo.x), fminf(bmin.y, lo.y), fminf(bmin.z, lo.z));
      bmax = V(fmaxf(bmax.x, hi.x), fmaxf(bmax.y, hi.y), fmaxf(bmax.z, hi.z));
    } else if (!strcmp(kw, "mat")) {
      scanf("%f %f %f %f", &mx0, &mz0, &mx1, &mz1);
      has_mat = 1;
    }
  }
  float cy = cosf(yaw * M_PI / 180), sy = sinf(yaw * M_PI / 180);
  float cp = cosf(pitch * M_PI / 180), sp = sinf(pitch * M_PI / 180);
  // Camera looks along -fw; yaw turns around y, pitch tilts down.
  v3 fw = norm(V(sy * cp, sp, cy * cp));
  v3 right = norm(cross(V(0, 1, 0), fw));
  v3 up = cross(fw, right);
  v3 key = norm(V(-0.45f, 0.85f, 0.55f));
  v3 rim = norm(V(0.6f, 0.3f, -0.8f));
  // Clay: soft moonlight lavender. Mat: deep indigo.
  v3 clay = V(0.70f, 0.69f, 0.82f), matc = V(0.20f, 0.20f, 0.36f);
  unsigned char *img = calloc((size_t)W * H * 4, 1);
  const int SS = 2;
  for (int py = 0; py < H; py++)
    for (int px = 0; px < W; px++) {
      v3 acc = V(0, 0, 0);
      float alpha = 0;
      for (int sy2 = 0; sy2 < SS; sy2++)
        for (int sx2 = 0; sx2 < SS; sx2++) {
          float u = ((px + (sx2 + 0.5f) / SS) / W - 0.5f) * scale;
          float v = -((py + (sy2 + 0.5f) / SS) / H - 0.5f) * scale * H / W;
          v3 ro = add(add(c, mul(right, u)), add(mul(up, v), mul(fw, 4.0f)));
          v3 rd = mul(fw, -1);
          float t = 0;
          int id = 0, hit = 0;
          for (int i = 0; i < 160; i++) {
            float d = scene(add(ro, mul(rd, t)), &id);
            if (d < 0.0006f) { hit = 1; break; }
            t += d;
            if (t > 9) break;
          }
          v3 col = V(0, 0, 0);
          float a = 0;
          if (hit) {
            v3 p = add(ro, mul(rd, t));
            v3 n = normal(p);
            float occ = ao(p, n);
            float dif = fmaxf(dot(n, key), 0) * shadow(add(p, mul(n, 0.004f)), key);
            float fill = 0.5f + 0.5f * n.y;
            float rl = powf(fmaxf(dot(n, rim), 0), 2.0f);
            float fres = powf(1 - fmaxf(dot(n, fw), 0), 3.0f);
            v3 base = id == 1 ? clay : matc;
            float lit = 0.9f * dif + 0.28f * fill * occ;
            col = mul(base, lit);
            col = add(col, mul(V(0.55f, 0.60f, 0.95f), (0.35f * rl + 0.25f * fres) * occ * (id == 1)));
            // A touch of warm bounce on the clay.
            col = add(col, mul(V(0.10f, 0.08f, 0.06f), occ * (id == 1)));
            a = 1;
          } else {
            // Soft contact shadow on an invisible floor, kept as alpha.
            if (rd.y < 0) {
              float tf = -ro.y / rd.y;
              v3 p = add(ro, mul(rd, tf));
              float s = 1 - shadow(add(p, V(0, 0.003f, 0)), V(0, 1, 0));
              float o = 1 - ao(p, V(0, 1, 0));
              a = fminf(0.55f * s + 0.6f * o, 0.6f);
              col = V(0, 0, 0);
            }
          }
          acc = add(acc, mul(col, a));
          alpha += a;
        }
      alpha /= SS * SS;
      v3 cc = alpha > 0 ? mul(acc, 1.0f / (alpha * SS * SS)) : V(0, 0, 0);
      unsigned char *o = img + ((size_t)py * W + px) * 4;
      o[0] = (unsigned char)(fminf(powf(fmaxf(cc.x, 0), 1 / 2.2f), 1) * 255);
      o[1] = (unsigned char)(fminf(powf(fmaxf(cc.y, 0), 1 / 2.2f), 1) * 255);
      o[2] = (unsigned char)(fminf(powf(fmaxf(cc.z, 0), 1 / 2.2f), 1) * 255);
      o[3] = (unsigned char)(fminf(alpha, 1) * 255);
    }
  fwrite(img, 1, (size_t)W * H * 4, stdout);
  return 0;
}
