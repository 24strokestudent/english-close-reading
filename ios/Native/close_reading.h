#ifndef CLOSE_READING_H
#define CLOSE_READING_H

#ifdef __cplusplus
extern "C" {
#endif

/* JSON text is returned from every call. Free it with cr_free_string. */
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

#ifdef __cplusplus
}
#endif

#endif /* CLOSE_READING_H */
