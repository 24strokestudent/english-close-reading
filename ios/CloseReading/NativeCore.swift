import Foundation
import CloseReadingCore

enum NativeCore {
    static func initialize(dataDir: String) -> String {
        dataDir.withCString { take(cr_init($0)) }
    }

    static func sampleArticle() -> String {
        take(cr_sample_article())
    }

    static func closeRead(text: String, settingsJSON: String) -> String {
        text.withCString { textPtr in
            settingsJSON.withCString { settingsPtr in
                take(cr_close_read(textPtr, settingsPtr))
            }
        }
    }

    static func lookup(word: String, settingsJSON: String) -> String {
        word.withCString { wordPtr in
            settingsJSON.withCString { settingsPtr in
                take(cr_lookup(wordPtr, settingsPtr))
            }
        }
    }

    static func readiness(settingsJSON: String) -> String {
        settingsJSON.withCString { take(cr_readiness($0)) }
    }

    static func loadVocab() -> String {
        take(cr_load_vocab())
    }

    static func addVocab(entryJSON: String) -> String {
        entryJSON.withCString { take(cr_add_vocab($0)) }
    }

    static func removeVocab(lemma: String) -> String {
        lemma.withCString { take(cr_remove_vocab($0)) }
    }

    static func clearVocab() -> String {
        take(cr_clear_vocab())
    }

    private static func take(_ pointer: UnsafeMutablePointer<CChar>?) -> String {
        guard let pointer else {
            return "{\"ok\":false,\"message\":\"原生核心没有返回结果。\"}"
        }
        defer { cr_free_string(pointer) }
        return String(cString: pointer)
    }
}
