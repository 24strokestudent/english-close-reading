package com.zhenghaotian.closereading

/**
 * One 抽背 round: shuffle the notebook, show one card at a time, and put
 * 「还没记住」 words back at the end of the queue until every word is remembered.
 */
internal class VocabReviewSession private constructor(
    private val queue: ArrayDeque<VocabEntry>,
    val totalCount: Int,
    val openingLemmas: List<String>,
) {
    private val rememberedLemmas = linkedSetOf<String>()
    private val seenLemmas = mutableSetOf<String>()
    private val firstPassRememberedLemmas = linkedSetOf<String>()

    var flipped: Boolean = false
        private set

    val current: VocabEntry?
        get() = queue.firstOrNull()

    val remainingCount: Int
        get() = queue.size

    val rememberedCount: Int
        get() = rememberedLemmas.size

    val firstPassRememberedCount: Int
        get() = firstPassRememberedLemmas.size

    val finished: Boolean
        get() = queue.isEmpty()

    fun remainingLemmas(): List<String> = queue.map { it.lemma }

    fun flip() {
        if (current != null) {
            flipped = true
        }
    }

    fun markRemembered(): Boolean {
        val card = current ?: return false
        if (!flipped) return false
        queue.removeFirst()
        rememberedLemmas += card.lemma
        if (card.lemma !in seenLemmas) {
            firstPassRememberedLemmas += card.lemma
        }
        seenLemmas += card.lemma
        flipped = false
        return true
    }

    fun markNotRemembered(): Boolean {
        val card = current ?: return false
        if (!flipped) return false
        queue.removeFirst()
        seenLemmas += card.lemma
        queue.addLast(card)
        flipped = false
        return true
    }

    companion object {
        fun start(
            entries: List<VocabEntry>,
            shuffle: (List<VocabEntry>) -> List<VocabEntry> = { it.shuffled() },
        ): VocabReviewSession? {
            if (entries.isEmpty()) return null
            val ordered = shuffle(entries.toList())
            if (ordered.isEmpty()) return null
            return VocabReviewSession(
                queue = ArrayDeque(ordered),
                totalCount = ordered.size,
                openingLemmas = ordered.map { it.lemma },
            )
        }
    }
}
