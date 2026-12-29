package com.audreyRetournayDiet.femSante.viewmodels

import com.audreyRetournayDiet.femSante.data.entities.AppUser
import com.audreyRetournayDiet.femSante.repository.ApiResult
import com.audreyRetournayDiet.femSante.repository.local.LocalAccountEraser
import com.audreyRetournayDiet.femSante.repository.remote.UserManager
import com.audreyRetournayDiet.femSante.shared.UserStore
import com.audreyRetournayDiet.femSante.util.MainDispatcherRule
import io.mockk.coEvery
import io.mockk.coVerify
import io.mockk.every
import io.mockk.mockk
import io.mockk.verify
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Rule
import org.junit.Test

/** Règle centrale : rien n'est effacé sur le téléphone sans confirmation du serveur. */
class AccountDeletionViewModelTest {

    @get:Rule
    val mainDispatcher = MainDispatcherRule()

    private val userStore = mockk<UserStore>(relaxed = true)
    private val userManager = mockk<UserManager>()
    private val eraser = mockk<LocalAccountEraser>(relaxed = true)
    private val viewModel = AccountViewModel(userStore, userManager, eraser)

    @Before
    fun setUp() {
        every { userStore.getUser() } returns AppUser("1", false, "test@femsante.fr", "secret", false)
    }

    @Test
    fun `succes serveur, les donnees locales sont effacees`() {
        coEvery { userManager.deleteAccount(any(), any()) } returns ApiResult.Success(mockk<JSONObject>(), "ok")

        viewModel.deleteAccount("secret")

        coVerify(exactly = 1) { eraser.erase("test@femsante.fr") }
        assertEquals(AccountViewModel.DeletionState.Done, viewModel.deletion.value)
        assertEquals(AccountViewModel.AccountState.LoggedOut, viewModel.state.value)
    }

    @Test
    fun `refus serveur, rien n'est efface`() {
        coEvery { userManager.deleteAccount(any(), any()) } returns ApiResult.Failure("Mot de passe incorrect")

        viewModel.deleteAccount("mauvais")

        coVerify(exactly = 0) { eraser.erase(any()) }
        verify(exactly = 0) { userStore.clearSession() }
        assertEquals(AccountViewModel.DeletionState.Error("Mot de passe incorrect"), viewModel.deletion.value)
    }

    @Test
    fun `mot de passe vide, aucun appel`() {
        viewModel.deleteAccount("")

        coVerify(exactly = 0) { userManager.deleteAccount(any(), any()) }
    }

    @Test
    fun `effacement local en echec, la session est quand meme fermee`() {
        coEvery { userManager.deleteAccount(any(), any()) } returns ApiResult.Success(mockk<JSONObject>(), "ok")
        coEvery { eraser.erase(any()) } throws IllegalStateException("base")

        viewModel.deleteAccount("secret")

        verify { userStore.clearSession() }
        assertEquals(AccountViewModel.AccountState.LoggedOut, viewModel.state.value)
    }
}
