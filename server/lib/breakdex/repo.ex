defmodule Breakdex.Repo do
  use Ecto.Repo,
    otp_app: :breakdex,
    adapter: Ecto.Adapters.Postgres
end
