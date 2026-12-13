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
// çağrılar MPV_ERROR_UNINITIALIZED (-20) döner — uygulama bu durumda oynatıcıyı
// hiç kurmadığı için bu fonksiyonlar zaten çağrılmaz.
//
// mpv başlıkları bilinçli olarak dahil edilmiyor: sürümler arasında imza
// değişiyor (0.37'de mpv_render_context_render `void` yerine `int` döndü) ve
// başlıkla çakışan tanım derlemeyi düşürüyordu. Göstergeler `void*`, dönüşler
// `int`; çağrı sözleşmesi ABI düzeyinde aynı kalıyor.

#include <dlfcn.h>
#include <stdlib.h>

namespace {

// mpv/client.h: MPV_ERROR_UNINITIALIZED
constexpr int kUninitializedError = -20;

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
    void* ctx,
    const char* name,
    const char* data) {
  using Fn = int (*)(void*, const char*, const char*);
  static Fn fn = MpvSymbol<Fn>("mpv_set_option_string");
  if (fn == nullptr) return kUninitializedError;
  return fn(ctx, name, data);
}

__attribute__((visibility("default"))) int mpv_get_property(
    void* ctx,
    const char* name,
    int format,
    void* data) {
  using Fn = int (*)(void*, const char*, int, void*);
  static Fn fn = MpvSymbol<Fn>("mpv_get_property");
  if (fn == nullptr) return kUninitializedError;
  return fn(ctx, name, format, data);
}

__attribute__((visibility("default"))) void mpv_free_node_contents(void* node) {
  using Fn = void (*)(void*);
  static Fn fn = MpvSymbol<Fn>("mpv_free_node_contents");
  if (fn == nullptr) return;
  fn(node);
}

__attribute__((visibility("default"))) int mpv_render_context_create(
    void** result,
    void* ctx,
    void* params) {
  using Fn = int (*)(void**, void*, void*);
  static Fn fn = MpvSymbol<Fn>("mpv_render_context_create");
  if (fn == nullptr) return kUninitializedError;
  return fn(result, ctx, params);
}

__attribute__((visibility("default"))) void mpv_render_context_free(void* ctx) {
  using Fn = void (*)(void*);
  static Fn fn = MpvSymbol<Fn>("mpv_render_context_free");
  if (fn == nullptr) return;
  fn(ctx);
}

__attribute__((visibility("default"))) int mpv_render_context_render(
    void* ctx,
    void* params) {
  using Fn = int (*)(void*, void*);
  static Fn fn = MpvSymbol<Fn>("mpv_render_context_render");
  if (fn == nullptr) return kUninitializedError;
  return fn(ctx, params);
}

__attribute__((visibility("default"))) void mpv_render_context_set_update_callback(
    void* ctx,
    void (*callback)(void*),
    void* data) {
  using Fn = void (*)(void*, void (*)(void*), void*);
  static Fn fn = MpvSymbol<Fn>("mpv_render_context_set_update_callback");
  if (fn == nullptr) return;
  fn(ctx, callback, data);
}

}  // extern "C"
