#include "core/config/engine.h"
#include "core/object/class_db.h"
#include "core/object/object.h"

extern "C" {
void vw_store_start(void (*callback)(const char *, const char *));
bool vw_store_enabled();
int32_t vw_store_profile_lane();
void vw_store_query(const char *);
void vw_store_restore(bool);
void vw_store_buy(const char *, const char *);
void vw_store_finish(const char *);
void vw_store_stop();
bool vw_ads_supported();
void vw_ads_command(const char *, int64_t, int32_t, void (*)(const char *, int64_t, int32_t));
}

class VolleyStoreKit : public Object {
    GDCLASS(VolleyStoreKit, Object);
    static void deliver(const char *kind, const char *payload) {
        if (instance) instance->call_deferred("emit_signal", "billing_event", String::utf8(kind), String::utf8(payload));
    }

protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("connectStore"), &VolleyStoreKit::connect_store);
        ClassDB::bind_method(D_METHOD("queryProducts", "ids"), &VolleyStoreKit::query);
        ClassDB::bind_method(D_METHOD("restorePurchases", "user_requested"), &VolleyStoreKit::restore);
        ClassDB::bind_method(D_METHOD("profileLane"), &VolleyStoreKit::profile_lane);
        ClassDB::bind_method(D_METHOD("canLaunch"), &VolleyStoreKit::can_launch);
        ClassDB::bind_method(D_METHOD("launchPurchase", "id", "quote"), &VolleyStoreKit::buy);
        ClassDB::bind_method(D_METHOD("finalizePurchase", "digest", "action"), &VolleyStoreKit::finish);
        ClassDB::bind_method(D_METHOD("releaseStore"), &VolleyStoreKit::release);
        ADD_SIGNAL(MethodInfo("billing_event", PropertyInfo(Variant::STRING, "kind"), PropertyInfo(Variant::STRING, "payload")));
    }

public:
    static VolleyStoreKit *instance;
    void connect_store() { vw_store_start(deliver); }
    void query(String ids) { vw_store_query(ids.utf8().get_data()); }
    void restore(bool user_requested) { vw_store_restore(user_requested); }
    int profile_lane() { return vw_store_profile_lane(); }
    bool can_launch() { return vw_store_enabled(); }
    void buy(String id, String quote) { vw_store_buy(id.utf8().get_data(), quote.utf8().get_data()); }
    void finish(String digest, String action) {
        if (action == "finish") vw_store_finish(digest.utf8().get_data());
    }
    void release() { vw_store_stop(); }
};

VolleyStoreKit *VolleyStoreKit::instance = nullptr;

class VolleyIOSAds : public Object {
    GDCLASS(VolleyIOSAds, Object);
protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("supported"), &VolleyIOSAds::supported);
        ClassDB::bind_method(D_METHOD("command", "action", "token", "value"), &VolleyIOSAds::command);
        ADD_SIGNAL(MethodInfo("ad_event", PropertyInfo(Variant::STRING, "kind"),
            PropertyInfo(Variant::INT, "token"), PropertyInfo(Variant::INT, "value")));
    }
public:
    static VolleyIOSAds *instance;
    static void deliver(const char *kind, int64_t token, int32_t value) {
        if (instance) instance->call_deferred("emit_signal", "ad_event", String::utf8(kind), token, value);
    }
    bool supported() { return vw_ads_supported(); }
    void command(String action, int64_t token, int32_t value) {
        vw_ads_command(action.utf8().get_data(), token, value, deliver);
    }
};
VolleyIOSAds *VolleyIOSAds::instance = nullptr;

void init_volley_store() {
    GDREGISTER_CLASS(VolleyIOSAds);
    VolleyIOSAds::instance = memnew(VolleyIOSAds);
    Engine::get_singleton()->add_singleton(Engine::Singleton("VolleyIOSAds", VolleyIOSAds::instance));
    GDREGISTER_CLASS(VolleyStoreKit);
    VolleyStoreKit::instance = memnew(VolleyStoreKit);
    Engine::get_singleton()->add_singleton(Engine::Singleton("VolleyStoreKit", VolleyStoreKit::instance));
}

void deinit_volley_store() {
    VolleyIOSAds::instance->command("stop", 0, 0);
    Engine::get_singleton()->remove_singleton("VolleyIOSAds");
    memdelete(VolleyIOSAds::instance);
    VolleyIOSAds::instance = nullptr;
    Engine::get_singleton()->remove_singleton("VolleyStoreKit");
    auto *instance = VolleyStoreKit::instance;
    VolleyStoreKit::instance = nullptr;
    instance->release();
    memdelete(instance);
}
