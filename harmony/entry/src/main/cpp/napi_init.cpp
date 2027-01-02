#include "napi/native_api.h"

#include <string>
#include <vector>

extern "C" {
char *cr_init(const char *data_dir);
char *cr_sample_article(void);
char *cr_close_read(const char *text, const char *settings_json);
char *cr_lookup(const char *word, const char *settings_json);
char *cr_readiness(const char *settings_json);
char *cr_load_vocab(void);
char *cr_add_vocab(const char *entry_json);
char *cr_remove_vocab(const char *lemma);
char *cr_clear_vocab(void);
char *cr_relay_balance(const char *token, const char *base_url);
char *cr_relay_redeem(const char *payload_json);
void cr_free_string(char *value);
}

namespace {

enum class CallKind {
    Init,
    Sample,
    CloseRead,
    Lookup,
    Readiness,
    LoadVocab,
    AddVocab,
    RemoveVocab,
    ClearVocab,
    RelayBalance,
    RelayRedeem,
};

struct AsyncCall {
    napi_async_work work = nullptr;
    napi_deferred deferred = nullptr;
    CallKind kind = CallKind::Sample;
    std::string first;
    std::string second;
    std::string result;
};

std::string TakeRustString(char *raw)
{
    if (raw == nullptr) {
        return "{\"ok\":false,\"message\":\"原生核心没有返回结果。\"}";
    }
    std::string value(raw);
    cr_free_string(raw);
    return value;
}

bool ReadStringArg(napi_env env, napi_value value, std::string &out)
{
    size_t length = 0;
    if (napi_get_value_string_utf8(env, value, nullptr, 0, &length) != napi_ok) {
        return false;
    }
    std::vector<char> buffer(length + 1, '\0');
    size_t written = 0;
    if (napi_get_value_string_utf8(env, value, buffer.data(), buffer.size(), &written) != napi_ok) {
        return false;
    }
    out.assign(buffer.data(), written);
    return true;
}

void Execute(napi_env env, void *data)
{
    (void)env;
    auto *call = static_cast<AsyncCall *>(data);
    switch (call->kind) {
        case CallKind::Init:
            call->result = TakeRustString(cr_init(call->first.c_str()));
            break;
        case CallKind::Sample:
            call->result = TakeRustString(cr_sample_article());
            break;
        case CallKind::CloseRead:
            call->result = TakeRustString(cr_close_read(call->first.c_str(), call->second.c_str()));
            break;
        case CallKind::Lookup:
            call->result = TakeRustString(cr_lookup(call->first.c_str(), call->second.c_str()));
            break;
        case CallKind::Readiness:
            call->result = TakeRustString(cr_readiness(call->first.c_str()));
            break;
        case CallKind::LoadVocab:
            call->result = TakeRustString(cr_load_vocab());
            break;
        case CallKind::AddVocab:
            call->result = TakeRustString(cr_add_vocab(call->first.c_str()));
            break;
        case CallKind::RemoveVocab:
            call->result = TakeRustString(cr_remove_vocab(call->first.c_str()));
            break;
        case CallKind::ClearVocab:
            call->result = TakeRustString(cr_clear_vocab());
            break;
        case CallKind::RelayBalance:
            call->result = TakeRustString(cr_relay_balance(call->first.c_str(), call->second.c_str()));
            break;
        case CallKind::RelayRedeem:
            call->result = TakeRustString(cr_relay_redeem(call->first.c_str()));
            break;
    }
}

void Complete(napi_env env, napi_status status, void *data)
{
    auto *call = static_cast<AsyncCall *>(data);
    napi_value result = nullptr;
    if (status == napi_ok) {
        napi_create_string_utf8(env, call->result.c_str(), call->result.size(), &result);
        napi_resolve_deferred(env, call->deferred, result);
    } else {
        napi_value message = nullptr;
        napi_create_string_utf8(env, "原生调用没有完成。", NAPI_AUTO_LENGTH, &message);
        napi_reject_deferred(env, call->deferred, message);
    }
    napi_delete_async_work(env, call->work);
    delete call;
}

napi_value StartCall(napi_env env, napi_callback_info info, CallKind kind, int stringArgs)
{
    size_t argc = 2;
    napi_value args[2] = {nullptr, nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);

    auto *call = new AsyncCall();
    call->kind = kind;
    if (stringArgs >= 1) {
        if (argc < 1 || !ReadStringArg(env, args[0], call->first)) {
            delete call;
            napi_throw_error(env, nullptr, "缺少字符串参数。");
            return nullptr;
        }
    }
    if (stringArgs >= 2) {
        if (argc < 2 || !ReadStringArg(env, args[1], call->second)) {
            delete call;
            napi_throw_error(env, nullptr, "缺少第二个字符串参数。");
            return nullptr;
        }
    }

    napi_value promise = nullptr;
    napi_create_promise(env, &call->deferred, &promise);
    napi_value resource = nullptr;
    napi_create_string_utf8(env, "closeReadingNative", NAPI_AUTO_LENGTH, &resource);
    napi_create_async_work(env, nullptr, resource, Execute, Complete, call, &call->work);
    napi_queue_async_work(env, call->work);
    return promise;
}

napi_value Init(napi_env env, napi_callback_info info)
{
    return StartCall(env, info, CallKind::Init, 1);
}
napi_value SampleArticle(napi_env env, napi_callback_info info)
{
    return StartCall(env, info, CallKind::Sample, 0);
}
napi_value CloseRead(napi_env env, napi_callback_info info)
{
    return StartCall(env, info, CallKind::CloseRead, 2);
}
napi_value Lookup(napi_env env, napi_callback_info info)
{
    return StartCall(env, info, CallKind::Lookup, 2);
}
napi_value Readiness(napi_env env, napi_callback_info info)
{
    return StartCall(env, info, CallKind::Readiness, 1);
}
napi_value LoadVocab(napi_env env, napi_callback_info info)
{
    return StartCall(env, info, CallKind::LoadVocab, 0);
}
napi_value AddVocab(napi_env env, napi_callback_info info)
{
    return StartCall(env, info, CallKind::AddVocab, 1);
}
napi_value RemoveVocab(napi_env env, napi_callback_info info)
{
    return StartCall(env, info, CallKind::RemoveVocab, 1);
}
napi_value ClearVocab(napi_env env, napi_callback_info info)
{
    return StartCall(env, info, CallKind::ClearVocab, 0);
}
napi_value RelayBalance(napi_env env, napi_callback_info info)
{
    return StartCall(env, info, CallKind::RelayBalance, 2);
}
napi_value RelayRedeem(napi_env env, napi_callback_info info)
{
    return StartCall(env, info, CallKind::RelayRedeem, 1);
}

napi_value RegisterModule(napi_env env, napi_value exports)
{
    napi_property_descriptor desc[] = {
        {"init", nullptr, Init, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"sampleArticle", nullptr, SampleArticle, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"closeRead", nullptr, CloseRead, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"lookup", nullptr, Lookup, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"readiness", nullptr, Readiness, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"loadVocab", nullptr, LoadVocab, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"addVocab", nullptr, AddVocab, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"removeVocab", nullptr, RemoveVocab, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"clearVocab", nullptr, ClearVocab, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"relayBalance", nullptr, RelayBalance, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"relayRedeem", nullptr, RelayRedeem, nullptr, nullptr, nullptr, napi_default, nullptr},
    };
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}

} // namespace

static napi_module closeReadingModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = RegisterModule,
    .nm_modname = "entry",
    .nm_priv = nullptr,
    .reserved = {0},
};

extern "C" __attribute__((constructor)) void RegisterCloseReadingModule(void)
{
    napi_module_register(&closeReadingModule);
}
