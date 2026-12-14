package com.audreyRetournayDiet.femSante.shared

import kotlin.test.Test
import kotlin.test.assertEquals

class SharedSmokeTest {

    @Test
    fun `le module shared compile et s'execute`() {
        assertEquals(42, SharedSmoke.answer())
    }
}
