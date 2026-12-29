package com.audreyRetournayDiet.femSante.repository.remote

import com.google.gson.JsonObject
import com.google.gson.JsonParser

/**
 * Extrait le message lisible d'une réponse d'erreur de l'API. Trois formats possibles :
 * `{"error": "..."}` (services), `{"errors": {"champ": ["..."]}}` (validation Laravel, 422) et
 * la limite de tentatives (429).
 *
 * @return null si la réponse ne contient rien d'exploitable.
 */
fun serverErrorMessage(statusCode: Int?, body: String?): String? {
    if (statusCode == 429) return "Trop de tentatives, réessayez dans une minute"

    val json: JsonObject = runCatching { JsonParser.parseString(body).asJsonObject }.getOrNull()
        ?: return null

    val error = runCatching { json.get("error").asString }.getOrNull()
    if (!error.isNullOrBlank()) return error

    return runCatching {
        json.getAsJsonObject("errors").entrySet().first().value.asJsonArray.first().asString
    }.getOrNull()
}
