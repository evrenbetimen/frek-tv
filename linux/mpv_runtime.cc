// libmpv sembollerini çalışma anında çözer.
//
// package:media_kit_video'nun Linux plugin'i libmpv'ye derleme anında bağlanıyor
// (DT_NEEDED). libmpv kurulu olmayan bir sistemde bu, uygulamanın tek satır Dart
// kodu çalışmadan "error while loading shared libraries" ile ölmesi demekti;
// ayrıca Ubuntu 22.04'te derlenen paket `libmpv.so.1` isterken 24.04 yalnızca
// `libmpv.so.2` sağladığı için `libmpv2` kurulu olsa bile uygulama açılmıyordu.
//
// Bu dosya plugin'in kullandığı yedi sembolü tanımlar ve gerçek kütüphaneyi ilk
// çağrıda yükler; `FREK_TV_LIBMPV` ile açık bir yol verilebilir. libmpv yoksa
// çağrılar MPV_ERROR_UNINITIALIZED döner — uygulama bu durumda oynatıcıyı hiç
// kurmadığı için bu fonksiyonlar zaten çağrılmaz.

#include <dlfcn.h>
#include <mpv/client.h>
#include <mpv/render_gl.h>
#include <stdlib.h>

namespace {

void* MpvLibrary() {
  static void* handle = nullptr;
  static bool attempted = false;
  if (attempted) return handle;
  attempted = true;
  const char* candidates[] = {
      getenv("FREK_TV_LIBMPV"),
      "libmpv.so.2",
      "libmpv.so.1",
      "libmpv.so",
  };
  for (const char* candidate : candidates) {
    if (candidate == nullptr || *candidate == '\0') continue;
    handle = dlopen(candidate, RTLD_NOW | RTLD_LOCAL);
    if (handle != nullptr) return handle;
  }
  return nullptr;
}

template <typename Fn>
Fn MpvSymbol(const char* name) {
  void* handle = MpvLibrary();
  if (handle == nullptr) return nullptr;
  return reinterpret_cast<Fn>(dlsym(handle, name));
}

}  // namespace

extern "C" {

__attribute__((visibility("default"))) int mpv_set_option_string(
    mpv_handle* ctx,
    const char* name,
    const char* data) {
  using Fn = int (*)(mpv_handle*, const char*, const char*);
  static Fn fn = MpvSymbol<Fn>("mpv_set_option_string");
  if (fn == nullptr) return MPV_ERROR_UNINITIALIZED;
  return fn(ctx, name, data);
}

__attribute__((visibility("default"))) int mpv_get_property(
    mpv_handle* ctx,
    const char* name,
    mpv_format format,
    void* data) {
  using Fn = int (*)(mpv_handle*, const char*, mpv_format, void*);
  static Fn fn = MpvSymbol<Fn>("mpv_get_property");
  if (fn == nullptr) return MPV_ERROR_UNINITIALIZED;
  return fn(ctx, name, format, data);
}

__attribute__((visibility("default"))) void mpv_free_node_contents(mpv_node* node) {
  using Fn = void (*)(mpv_node*);
  static Fn fn = MpvSymbol<Fn>("mpv_free_node_contents");
  if (fn == nullptr) return;
  fn(node);
}

__attribute__((visibility("default"))) int mpv_render_context_create(
    mpv_render_context** res,
    mpv_handle* mpv,
    mpv_render_param* params) {
  using Fn = int (*)(mpv_render_context**, mpv_handle*, mpv_render_param*);
  static Fn fn = MpvSymbol<Fn>("mpv_render_context_create");
  if (fn == nullptr) return MPV_ERROR_UNINITIALIZED;
  return fn(res, mpv, params);
}

__attribute__((visibility("default"))) void mpv_render_context_free(
    mpv_render_context* ctx) {
  using Fn = void (*)(mpv_render_context*);
  static Fn fn = MpvSymbol<Fn>("mpv_render_context_free");
  if (fn == nullptr) return;
  fn(ctx);
}

__attribute__((visibility("default"))) void mpv_render_context_render(
    mpv_render_context* ctx,
    mpv_render_param* params) {
  using Fn = void (*)(mpv_render_context*, mpv_render_param*);
  static Fn fn = MpvSymbol<Fn>("mpv_render_context_render");
  if (fn == nullptr) return;
  fn(ctx, params);
}

__attribute__((visibility("default"))) void mpv_render_context_set_update_callback(
    mpv_render_context* ctx,
    mpv_render_update_fn callback,
    void* callback_data) {
  using Fn = void (*)(mpv_render_context*, mpv_render_update_fn, void*);
  static Fn fn = MpvSymbol<Fn>("mpv_render_context_set_update_callback");
  if (fn == nullptr) return;
  fn(ctx, callback, callback_data);
}

}  // extern "C"
