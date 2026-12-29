package com.audreyRetournayDiet.femSante.features.main

import android.content.Intent
import android.os.Bundle
import android.text.InputType
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.TextView
import android.widget.Toast
import androidx.appcompat.app.AlertDialog
import androidx.core.view.isVisible
import androidx.fragment.app.Fragment
import androidx.fragment.app.viewModels
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.repeatOnLifecycle
import com.audreyRetournayDiet.femSante.BuildConfig
import com.audreyRetournayDiet.femSante.R
import com.audreyRetournayDiet.femSante.shared.UserStore
import com.audreyRetournayDiet.femSante.viewmodels.AccountViewModel
import com.audreyRetournayDiet.femSante.features.login.ForgottenActivity
import com.audreyRetournayDiet.femSante.features.login.PaymentActivity
import com.audreyRetournayDiet.femSante.features.login.LoginActivity
import com.audreyRetournayDiet.femSante.shared.viewers.PdfActivity
import dagger.hilt.android.AndroidEntryPoint
import kotlinx.coroutines.launch
import timber.log.Timber

/**
 * Fragment gérant l'espace "Mon Compte" de l'utilisatrice.
 * * Ce composant permet de :
 * - Visualiser les informations de profil (email, statut d'accès).
 * - Gérer l'abonnement (accès au tunnel de paiement si non premium à vie).
 * - Consulter les documents légaux (CGU, CGV, etc.) via [PdfActivity].
 * - Modifier le mot de passe via [ForgottenActivity].
 * - Se déconnecter proprement de l'application.
 * - Supprimer définitivement le compte.
 */
@AndroidEntryPoint
class AccountFragment : Fragment() {

    private val viewModel: AccountViewModel by viewModels()
    private lateinit var cgu: Button
    private lateinit var cgv: Button
    private lateinit var legal: Button
    private lateinit var confidentiality: Button
    private lateinit var passwordChange: Button
    private lateinit var preferences: Button
    private lateinit var login: TextView
    private lateinit var update: Button
    private lateinit var debugToggleAccess: Button
    private lateinit var logout: Button
    private lateinit var deleteAccount: Button

    override fun onCreateView(
        inflater: LayoutInflater, container: ViewGroup?,
        savedInstanceState: Bundle?,
    ): View? {
        Timber.d("onCreateView: Initialisation du profil utilisateur")
        val view = inflater.inflate(R.layout.fragment_account, container, false)

        initViews(view)
        setupObservers()
        setupStaticListeners()

        viewModel.loadUserProfile()

        return view
    }

    private fun initViews(view: View) {
        login = view.findViewById(R.id.textViewLogin)
        cgu = view.findViewById(R.id.buttonCGU)
        cgv = view.findViewById(R.id.buttonCGV)
        legal = view.findViewById(R.id.buttonLegalMentions)
        confidentiality = view.findViewById(R.id.buttonConfidentiality)
        passwordChange = view.findViewById(R.id.buttonPasswordChanged)
        preferences = view.findViewById(R.id.buttonPreferences)
        update = view.findViewById(R.id.buttonUpdateAbonnement)
        debugToggleAccess = view.findViewById(R.id.buttonDebugToggleAccess)
        logout = view.findViewById(R.id.buttonLogout)
        deleteAccount = view.findViewById(R.id.buttonDeleteAccount)
    }

    private fun setupObservers() {
        viewLifecycleOwner.lifecycleScope.launch {
            viewLifecycleOwner.repeatOnLifecycle(Lifecycle.State.STARTED) {
                launch { viewModel.state.collect { handleAccountState(it) } }
                launch { viewModel.deletion.collect { handleDeletionState(it) } }
            }
        }
    }

    private fun handleAccountState(state: AccountViewModel.AccountState) {
        when (state) {
            is AccountViewModel.AccountState.Success -> {
                val user = state.user
                Timber.i("Profil chargé : ${user.email} (Lifetime: ${user.lifetimeAccess})")

                login.text = user.email

                // Gestion dynamique du bouton d'abonnement :
                // Masqué (sans réserver d'espace) si l'utilisatrice possède déjà l'accès à vie.
                update.visibility = if (user.lifetimeAccess) View.GONE else View.VISIBLE

                update.setOnClickListener {
                    Timber.d("Navigation : Tunnel de paiement (Mise à jour pour ${user.email})")
                    val intentTarget = Intent(activity, PaymentActivity::class.java).apply {
                        putExtra("map", hashMapOf("email" to user.email, "password" to user.password))
                        putExtra("repay", true)
                        putExtra("update", "Oui")
                    }
                    startActivity(intentTarget)
                }
            }
            is AccountViewModel.AccountState.LoggedOut -> {
                Timber.i("Déconnexion réussie. Redirection vers LoginActivity.")
                navigateToLogin()
            }
            else -> { Timber.e("Erreur détectée dans le profil") }
        }
    }

    private fun handleDeletionState(state: AccountViewModel.DeletionState) {
        deleteAccount.isEnabled = state != AccountViewModel.DeletionState.InProgress
        when (state) {
            is AccountViewModel.DeletionState.Error -> {
                Toast.makeText(requireContext(), state.message, Toast.LENGTH_LONG).show()
                viewModel.onDeletionErrorShown()
            }
            AccountViewModel.DeletionState.Done ->
                Toast.makeText(requireContext(), R.string.delete_account_done, Toast.LENGTH_LONG).show()
            else -> Unit
        }
    }

    private fun confirmAccountDeletion() {
        val password = EditText(requireContext()).apply {
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD
            hint = getString(R.string.delete_account_password_hint)
        }
        val margin = (24 * resources.displayMetrics.density).toInt()
        val container = FrameLayout(requireContext()).apply {
            setPadding(margin, 0, margin, 0)
            addView(password)
        }

        AlertDialog.Builder(requireContext())
            .setTitle(R.string.delete_account_title)
            .setMessage(R.string.delete_account_message)
            .setView(container)
            .setNegativeButton(R.string.delete_account_cancel, null)
            .setPositiveButton(R.string.delete_account_confirm) { _, _ ->
                viewModel.deleteAccount(password.text.toString())
            }
            .show()
    }

    private fun setupStaticListeners() {
        deleteAccount.setOnClickListener { confirmAccountDeletion() }

        logout.setOnClickListener {
            Timber.d("Action : Demande de déconnexion")
            viewModel.logout()
        }

        // Mapping des boutons PDF pour éviter la redondance de code
        val pdfMap = mapOf(
            cgu to "Conditions générales d'utilisation.pdf",
            cgv to "Conditions générales de vente.pdf",
            legal to "Mentions légales.pdf",
            confidentiality to "Politiques de confidentialité.pdf"
        )

        pdfMap.forEach { (button, fileName) ->
            button.setOnClickListener {
                Timber.d("Visualisation document : $fileName")
                startActivity(Intent(activity, PdfActivity::class.java).apply {
                    putExtra("PDF", fileName)
                })
            }
        }

        passwordChange.setOnClickListener {
            Timber.d("Navigation : Écran de modification du mot de passe")
            startActivity(Intent(activity, ForgottenActivity::class.java))
        }

        preferences.setOnClickListener {
            Timber.d("Navigation : Écran des préférences utilisateur")
            startActivity(Intent(activity, PreferencesActivity::class.java))
        }

        // Visible seulement en debug : reconnexion normale restaure la vraie valeur serveur.
        debugToggleAccess.isVisible = BuildConfig.DEBUG
        debugToggleAccess.setOnClickListener {
            val store = UserStore(requireContext())
            store.toggleAccessForTesting()
            val message = if (store.hasContentAccess()) "Accès premium (test)" else "Accès verrouillé (test)"
            Timber.d("Debug : $message")
            Toast.makeText(requireContext(), message, Toast.LENGTH_SHORT).show()
        }
    }

    /**
     * Redirige l'utilisatrice vers l'écran de connexion en vidant la pile d'activités.
     */
    private fun navigateToLogin() {
        val intent = Intent(activity, LoginActivity::class.java).apply {
            // Empêche l'utilisateur de revenir en arrière après déconnexion
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
        }
        startActivity(intent)
        activity?.finish()
    }
}