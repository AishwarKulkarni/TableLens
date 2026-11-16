# Silent Anonymous Authentication for Guest Row Level Security

We decided to use Supabase anonymous sign-in (`signInAnonymously()`) in the background upon QR code scanning without any guest prompts. This attaches a persistent session identity (`auth.uid()`) to Postgres Row Level Security (RLS) policies, ensuring guests can securely read only their own table's order history and submit orders, while preventing external actors from inspecting other dining tables.
