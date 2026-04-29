using FirebaseAdmin;
using FirebaseAdmin.Auth;

namespace DOGD_API.Application.Services.Auth
{
    public class FirebaseAuthService : IFirebaseAuthService
    {
        public async Task<FirebaseToken> VerifyIdTokenAsync(string idToken)
        {
            try
            {
                if (!HasFirebaseApp())
                {
                    throw new InvalidOperationException(
                        "Firebase Admin SDK is not configured. Set Firebase:CredentialsPath or GOOGLE_APPLICATION_CREDENTIALS before verifying Firebase tokens.");
                }

                return await FirebaseAuth.DefaultInstance.VerifyIdTokenAsync(idToken);
            }
            catch (InvalidOperationException)
            {
                throw;
            }
            catch (Exception ex)
            {
                throw new UnauthorizedAccessException("Invalid Firebase ID token", ex);
            }
        }

        private static bool HasFirebaseApp()
        {
            try
            {
                return FirebaseApp.DefaultInstance != null;
            }
            catch
            {
                return false;
            }
        }
    }
}
