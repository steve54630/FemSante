package com.audreyRetournayDiet.femSante.repository.remote

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class ServerErrorsTest {

    @Test
    fun `message d'un service`() {
        assertEquals("Mot de passe incorrect", serverErrorMessage(400, """{"error":"Mot de passe incorrect"}"""))
    }

    @Test
    fun `premier message d'un refus de validation`() {
        val body = """{"message":"x","errors":{"email":["Cet email existe déjà"]}}"""
        assertEquals("Cet email existe déjà", serverErrorMessage(422, body))
    }

    @Test
    fun `limite de tentatives`() {
        assertEquals("Trop de tentatives, réessayez dans une minute", serverErrorMessage(429, """{"message":"x"}"""))
    }

    @Test
    fun `rien d'exploitable`() {
        assertNull(serverErrorMessage(500, "<html>Erreur</html>"))
        assertNull(serverErrorMessage(500, """{"message":"Server Error"}"""))
        assertNull(serverErrorMessage(null, null))
    }
}
