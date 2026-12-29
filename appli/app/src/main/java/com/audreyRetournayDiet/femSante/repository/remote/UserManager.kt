package com.audreyRetournayDiet.femSante.repository.remote

import android.content.Context
import com.android.volley.DefaultRetryPolicy
import com.android.volley.Request
import com.android.volley.RequestQueue
import com.android.volley.toolbox.JsonObjectRequest
import com.android.volley.toolbox.Volley
import com.audreyRetournayDiet.femSante.API_URL
import com.audreyRetournayDiet.femSante.repository.ApiResult
import com.audreyRetournayDiet.femSante.shared.Utilitaires
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.suspendCancellableCoroutine
import org.json.JSONObject
import timber.log.Timber
import javax.inject.Inject
import kotlin.coroutines.resume

@OptIn(ExperimentalCoroutinesApi::class)
class UserManager @Inject constructor(
    @ApplicationContext private val context: Context
) {

    private val queue: RequestQueue = Volley.newRequestQueue(context)

    private suspend fun postRequest(
        endpoint: String,
        parameters: JSONObject,
        successMessage: String? = null
    ): ApiResult<JSONObject> = suspendCancellableCoroutine { cont ->

        val url = "${API_URL}$endpoint"
        // Les paramètres contiennent le mot de passe : ne jamais les journaliser.
        Timber.d("Appel réseau : $endpoint")

        val request = object : JsonObjectRequest(
            Request.Method.POST,
            url,
            parameters,
            { response ->
                try {
                    val ok = Utilitaires.onApiResponse(response, context)

                    if (ok) {
                        Timber.i(
                            "Succès sur $endpoint : ${
                                response.optString(
                                    "message",
                                    "Pas de détail"
                                )
                            }"
                        )
                        cont.resume(ApiResult.Success(response, successMessage ?: "Succès"))
                    } else {
                        val errorMsg = response.optString("error", "Erreur serveur")
                        Timber.w("Refus serveur sur $endpoint : $errorMsg")
                        cont.resume(ApiResult.Failure(errorMsg))
                    }
                } catch (e: Exception) {
                    Timber.e(e, "Erreur de parsing sur $endpoint")
                    cont.resume(ApiResult.Failure("Format de réponse invalide"))
                }
            },
            { error ->
                // Volley route tout code HTTP non-2xx ici : on relit le corps pour ne pas
                // perdre le message métier derrière un générique "Erreur de connexion".
                val serverError = serverErrorMessage(
                    error.networkResponse?.statusCode,
                    error.networkResponse?.data?.toString(Charsets.UTF_8)
                )
                val errorMessage = serverError ?: error.localizedMessage ?: "Problème réseau ou Timeout"
                Timber.e("Erreur connexion sur $endpoint : $errorMessage")
                cont.resume(ApiResult.Failure(serverError ?: "Erreur de connexion au serveur"))
            }
        ) {
            // Sans cet en-tête, Laravel répond à un refus de validation par une redirection
            // HTML au lieu d'un JSON exploitable.
            override fun getHeaders(): MutableMap<String, String> =
                mutableMapOf("Accept" to "application/json")
        }

        // Pas de renvoi automatique : ces requêtes ne sont pas rejouables (une seconde
        // inscription ou suppression échouerait alors que la première a réussi).
        request.retryPolicy = DefaultRetryPolicy(TIMEOUT_MS, 0, DefaultRetryPolicy.DEFAULT_BACKOFF_MULT)

        queue.add(request)
    }

    suspend fun verifyEmail(parameters: JSONObject): ApiResult<JSONObject> =
        postRequest("/user/check-email", parameters)

    suspend fun createUser(parameters: JSONObject): ApiResult<JSONObject> =
        postRequest("/user/register", parameters, "Inscription réussie")

    suspend fun connectUser(parameters: JSONObject): ApiResult<JSONObject> =
        postRequest("/user/connect", parameters, "Connexion réussie")

    suspend fun changePassword(parameters: JSONObject): ApiResult<JSONObject> =
        postRequest("/user/forgotten-password", parameters, "Mot de passe changé")

    suspend fun updateUser(parameters: JSONObject): ApiResult<JSONObject> =
        postRequest("/user/update", parameters, "Mise à jour de l'abonnement effectuée")

    suspend fun activateFreeTrial(parameters: JSONObject): ApiResult<JSONObject> =
        postRequest("/user/free-trial", parameters, "Essai gratuit activé")

    /** Supprime définitivement le compte côté serveur. */
    suspend fun deleteAccount(email: String, password: String): ApiResult<JSONObject> =
        postRequest(
            "/user/delete-account",
            JSONObject().put("email", email).put("password", password),
            "Compte supprimé"
        )

    private companion object {
        const val TIMEOUT_MS = 15_000
    }
}