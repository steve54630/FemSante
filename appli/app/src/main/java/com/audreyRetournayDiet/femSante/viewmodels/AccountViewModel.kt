package com.audreyRetournayDiet.femSante.viewmodels

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.audreyRetournayDiet.femSante.data.entities.AppUser
import com.audreyRetournayDiet.femSante.repository.ApiResult
import com.audreyRetournayDiet.femSante.repository.local.LocalAccountEraser
import com.audreyRetournayDiet.femSante.repository.remote.UserManager
import com.audreyRetournayDiet.femSante.shared.UserStore
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import timber.log.Timber
import javax.inject.Inject

/**
 * ViewModel gérant les informations du compte et la fin de session.
 *
 * ### Rôle :
 * 1. Extraire les informations de l'utilisatrice depuis le stockage local ([UserStore]).
 * 2. Gérer la déconnexion sécurisée en nettoyant les préférences.
 * 3. Notifier l'UI pour rediriger vers l'écran de Login si aucune session n'est active.
 * 4. Supprimer le compte, sur le serveur puis sur le téléphone.
 */
@HiltViewModel
class AccountViewModel @Inject constructor(
    private val userStore: UserStore,
    private val userManager: UserManager,
    private val localAccountEraser: LocalAccountEraser
) : ViewModel() {

    /**
     * Représente les différents états possibles de l'écran Mon Compte.
     */
    sealed class AccountState {
        object Idle : AccountState()
        data class Success(val user: AppUser) : AccountState()
        object LoggedOut : AccountState()
    }

    private val _state = MutableStateFlow<AccountState>(AccountState.Idle)
    val state: StateFlow<AccountState> = _state

    /** Avancement de la suppression de compte. */
    sealed class DeletionState {
        object Idle : DeletionState()
        object InProgress : DeletionState()
        object Done : DeletionState()
        data class Error(val message: String) : DeletionState()
    }

    private val _deletion = MutableStateFlow<DeletionState>(DeletionState.Idle)
    val deletion: StateFlow<DeletionState> = _deletion

    /**
     * Charge les données de l'utilisatrice.
     * Si aucune donnée n'est trouvée, déclenche l'état [com.audreyRetournayDiet.femSante.viewmodels.AccountViewModel.AccountState.LoggedOut].
     */
    fun loadUserProfile() {
        Timber.d("Tentative de chargement du profil utilisateur depuis le UserStore")

        val user = userStore.getUser()
        if (user != null) {
            Timber.i("Profil chargé avec succès pour l'utilisateur ID: ${user.id}")
            _state.value = AccountState.Success(user)
        } else {
            Timber.w("Aucune session active trouvée. Redirection vers LoggedOut.")
            _state.value = AccountState.LoggedOut
        }
    }

    /**
     * Supprime les jetons d'accès et les infos utilisateur du téléphone.
     * Effectue un audit de sécurité pour confirmer l'effacement.
     */
    fun logout() {
        Timber.i("Action de déconnexion déclenchée par l'utilisateur.")
        userStore.clearSession()

        // Vérification de sécurité pour s'assurer qu'aucune donnée résiduelle ne persiste
        if (userStore.getUser() == null) {
            Timber.d("Session effacée avec succès du stockage local.")
        } else {
            Timber.e("Erreur critique : La session n'a pas pu être effacée !")
        }

        _state.value = AccountState.LoggedOut
    }

    /**
     * Supprime le compte. Les données du téléphone ne sont effacées **que si** le serveur a
     * confirmé, pour ne jamais perdre le journal sur un mot de passe erroné ou hors ligne.
     */
    fun deleteAccount(password: String) {
        val user = userStore.getUser() ?: return
        if (_deletion.value == DeletionState.InProgress) return
        if (password.isBlank()) {
            _deletion.value = DeletionState.Error("Veuillez saisir votre mot de passe")
            return
        }

        _deletion.value = DeletionState.InProgress
        viewModelScope.launch {
            when (val result = userManager.deleteAccount(user.email, password)) {
                is ApiResult.Success -> {
                    // Le compte n'existe plus : un échec local ne doit pas retenir la session.
                    try {
                        localAccountEraser.erase(user.email)
                    } catch (e: Exception) {
                        Timber.e(e, "Effacement local incomplet après suppression du compte")
                        userStore.clearSession()
                    }
                    _deletion.value = DeletionState.Done
                    _state.value = AccountState.LoggedOut
                }
                is ApiResult.Failure -> _deletion.value = DeletionState.Error(result.message)
            }
        }
    }

    /** À appeler une fois l'erreur affichée. */
    fun onDeletionErrorShown() {
        _deletion.value = DeletionState.Idle
    }
}
