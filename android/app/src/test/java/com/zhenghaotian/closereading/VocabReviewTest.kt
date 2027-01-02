package com.zhenghaotian.closereading

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class VocabReviewTest {
    @Test
    fun emptyNotebookDoesNotStartARound() {
        assertNull(VocabReviewSession.start(emptyList()))
    }

    @Test
    fun startUsesTheShuffledOrder() {
        val session = VocabReviewSession.start(sampleWords("apple", "book", "cloud")) { words ->
            words.reversed()
        }!!
        assertEquals(listOf("cloud", "book", "apple"), session.openingLemmas)
        assertEquals("cloud", session.current?.lemma)
        assertEquals(3, session.totalCount)
        assertEquals(3, session.remainingCount)
        assertFalse(session.flipped)
    }

    @Test
    fun cannotMarkACardBeforeItIsFlipped() {
        val session = VocabReviewSession.start(sampleWords("apple", "book")) { it }!!
        assertFalse(session.markRemembered())
        assertFalse(session.markNotRemembered())
        assertEquals("apple", session.current?.lemma)
        assertEquals(listOf("apple", "book"), session.remainingLemmas())
    }

    @Test
    fun rememberedWordsLeaveTheQueue() {
        val session = VocabReviewSession.start(sampleWords("apple", "book", "cloud")) { it }!!
        session.flip()
        assertTrue(session.markRemembered())
        assertEquals(listOf("book", "cloud"), session.remainingLemmas())
        assertEquals(1, session.rememberedCount)
        assertFalse(session.flipped)
        assertEquals("book", session.current?.lemma)
    }

    @Test
    fun forgottenWordsComeBackBeforeTheRoundEnds() {
        val session = VocabReviewSession.start(sampleWords("apple", "book", "cloud")) { it }!!

        session.flip()
        assertTrue(session.markNotRemembered())
        assertEquals(listOf("book", "cloud", "apple"), session.remainingLemmas())

        session.flip()
        assertTrue(session.markRemembered())
        session.flip()
        assertTrue(session.markRemembered())

        assertEquals(listOf("apple"), session.remainingLemmas())
        assertEquals("apple", session.current?.lemma)
        assertFalse(session.finished)
        assertEquals(2, session.rememberedCount)

        session.flip()
        assertTrue(session.markRemembered())
        assertTrue(session.finished)
        assertEquals(3, session.rememberedCount)
        assertEquals(2, session.firstPassRememberedCount)
        assertNull(session.current)
    }

    @Test
    fun aSingleForgottenWordReturnsImmediately() {
        val session = VocabReviewSession.start(sampleWords("apple")) { it }!!
        session.flip()
        assertTrue(session.markNotRemembered())
        assertEquals(listOf("apple"), session.remainingLemmas())
        assertFalse(session.finished)
        session.flip()
        assertTrue(session.markRemembered())
        assertTrue(session.finished)
        assertEquals(1, session.rememberedCount)
        assertEquals(0, session.firstPassRememberedCount)
    }

    @Test
    fun firstPassRememberedCountIgnoresLaterRetries() {
        val session = VocabReviewSession.start(sampleWords("apple", "book")) { it }!!
        session.flip()
        session.markRemembered()
        session.flip()
        session.markNotRemembered()
        session.flip()
        session.markRemembered()
        assertTrue(session.finished)
        assertEquals(2, session.rememberedCount)
        assertEquals(1, session.firstPassRememberedCount)
    }

    @Test
    fun startCopiesTheNotebookAndDefaultShuffleKeepsEveryWord() {
        val notebook = sampleWords("apple", "book", "cloud").toMutableList()
        val session = VocabReviewSession.start(notebook)!!
        notebook.clear()
        assertEquals(3, session.totalCount)
        assertEquals(setOf("apple", "book", "cloud"), session.openingLemmas.toSet())
        assertEquals(3, session.remainingCount)
        assertFalse(session.finished)
    }

    @Test
    fun remainingCountTracksRememberedAndReturnedCards() {
        val session = VocabReviewSession.start(sampleWords("apple", "book")) { it }!!
        assertEquals(2, session.remainingCount)
        session.flip()
        session.flip()
        assertTrue(session.flipped)
        assertTrue(session.markRemembered())
        assertEquals(1, session.remainingCount)
        session.flip()
        assertTrue(session.markNotRemembered())
        assertEquals(1, session.remainingCount)
        assertEquals("book", session.current?.lemma)
        session.flip()
        assertTrue(session.markRemembered())
        assertTrue(session.finished)
        assertEquals(0, session.remainingCount)
        assertFalse(session.markRemembered())
        assertFalse(session.markNotRemembered())
        session.flip()
        assertFalse(session.flipped)
        assertNull(session.current)
    }

    private fun sampleWords(vararg lemmas: String): List<VocabEntry> {
        return lemmas.map { lemma ->
            VocabEntry(
                lemma = lemma,
                surface = lemma,
                ipa = "",
                pos = "",
                senses = emptyList(),
                example = "",
                exampleZh = "",
            )
        }
    }
}
