//! English close-reading core rewritten from the local Python site.
//! Article text, model output, and dictionary strings are untrusted display text.

pub mod ai;
pub mod bridge;
pub mod dictionary;
pub mod lemmatizer;
pub mod relay;
pub mod session;
pub mod settings;
pub mod splitter;
pub mod tokenize;
pub mod vocab;
pub mod vocab_import;

#[cfg(feature = "android")]
mod android_jni;

#[cfg(any(feature = "ohos", feature = "ios"))]
pub mod c_ffi;

pub use dictionary::Dictionary;
pub use session::{close_read, CloseReadResult};
pub use settings::Settings;
pub use splitter::{enumerate_sentences, split_sentences, Sentence};

pub const SAMPLE_ARTICLE: &str = include_str!("../../../sample/article.txt");
pub const CLOSE_READING_PROMPT: &str = include_str!("../../../prompts/close_reading.txt");
pub const REPAIR_PROMPT: &str = include_str!("../../../prompts/repair.txt");

pub const LEXICON_JSON: &str = include_str!("../../../data/lexicon.json");
pub const LEMMAS_JSON: &str = include_str!("../../../data/lemmas.json");
pub const IRREGULARS_JSON: &str = include_str!("../../../data/irregulars.json");
pub const OVERRIDES_JSON: &str = include_str!("../../../data/overrides.json");
pub const EXAMPLES_JSON: &str = include_str!("../../../data/examples.json");

use std::sync::OnceLock;

static DICTIONARY: OnceLock<Dictionary> = OnceLock::new();

pub fn embedded_dictionary() -> &'static Dictionary {
    DICTIONARY.get_or_init(|| {
        Dictionary::from_embedded().expect("bundled dictionary should load")
    })
}

pub fn sample_article() -> &'static str {
    SAMPLE_ARTICLE.trim()
}
