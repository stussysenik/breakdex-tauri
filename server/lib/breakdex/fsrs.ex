defmodule Breakdex.Fsrs do
  @moduledoc """
  Minimal FSRS (Free Spaced Repetition Scheduler) implementation in Elixir.

  Implements the FSRS-4.5 algorithm with four ratings: Again, Hard, Good, Easy.
  Each card tracks state, stability, difficulty, reps, lapses, and scheduling metadata.

  ## Card States

  - 0: New        — never reviewed
  - 1: Learning   — initial acquisition phase
  - 2: Review     — graduated to long-term review
  - 3: Relearning — lapsed and re-entering learning

  ## Ratings

  - 1: Again — complete failure, reset
  - 2: Hard  — recalled with significant difficulty
  - 3: Good  — recalled with moderate effort
  - 4: Easy  — recalled effortlessly
  """

  @state_new 0
  @state_learning 1
  @state_review 2
  @state_relearning 3

  @rating_again 1
  @rating_hard 2
  @rating_good 3
  @rating_easy 4

  @state_labels %{
    @state_new => "New",
    @state_learning => "Learning",
    @state_review => "Review",
    @state_relearning => "Relearning"
  }

  @rating_names %{
    "again" => @rating_again,
    "hard" => @rating_hard,
    "good" => @rating_good,
    "easy" => @rating_easy
  }

  # FSRS-4.5 default parameters (request_retention = 0.85)
  @request_retention 0.85
  @w [
    0.4072, 1.1829, 3.1262, 15.4722,
    7.2102, 0.5316, 1.0651, 0.0589,
    1.5330, 0.1544, 1.0166, 1.9426,
    0.1111, 0.2959, 2.2690, 0.2491,
    2.9898, 0.5100, 0.6093
  ]

  @doc "State label map: 0 => \"New\", 1 => \"Learning\", etc."
  def state_labels, do: @state_labels

  @doc "Rating name to integer map."
  def rating_names, do: @rating_names

  @doc """
  Returns a new empty card, ready for first review.
  """
  def empty_card(now \\ DateTime.utc_now()) do
    %{
      due: now,
      stability: 0.0,
      difficulty: 0.0,
      elapsed_days: 0,
      scheduled_days: 0,
      reps: 0,
      lapses: 0,
      state: @state_new,
      last_review: nil
    }
  end

  @doc """
  Schedule a card after a review with the given rating.

  Returns the updated card map with new due date, stability, difficulty, etc.

  ## Parameters

  - `card` — a card map (as returned by `empty_card/1` or a previous `review/3`)
  - `rating` — integer 1-4 or string "again"/"hard"/"good"/"easy"
  - `now` — the current UTC datetime (defaults to `DateTime.utc_now()`)
  """
  def review(card, rating, now \\ DateTime.utc_now())

  def review(card, rating, now) when is_binary(rating) do
    review(card, Map.fetch!(@rating_names, rating), now)
  end

  def review(card, rating, now) when rating in [@rating_again, @rating_hard, @rating_good, @rating_easy] do
    elapsed_days = elapsed_since(card, now)
    card = %{card | elapsed_days: elapsed_days}

    case card.state do
      @state_new -> review_new(card, rating, now)
      @state_learning -> review_learning(card, rating, now)
      @state_review -> review_review(card, rating, now)
      @state_relearning -> review_relearning(card, rating, now)
    end
  end

  # --- New card review ---

  defp review_new(card, rating, now) do
    init_difficulty = clamp_difficulty(init_difficulty(rating))
    init_stability = init_stability(rating)

    {state, scheduled_days} =
      case rating do
        @rating_again -> {@state_learning, schedule_minutes(1)}
        @rating_hard -> {@state_learning, schedule_minutes(5)}
        @rating_good -> {@state_review, next_interval(init_stability)}
        @rating_easy -> {@state_review, next_interval(init_stability)}
      end

    due = DateTime.add(now, scheduled_days * 86400, :second)

    %{card |
      stability: init_stability,
      difficulty: init_difficulty,
      due: due,
      scheduled_days: scheduled_days,
      reps: card.reps + 1,
      state: state,
      last_review: now
    }
  end

  # --- Learning card review ---

  defp review_learning(card, rating, now) do
    {state, scheduled_days, stability} =
      case rating do
        @rating_again ->
          {@state_learning, schedule_minutes(5), card.stability}
        @rating_hard ->
          {@state_learning, schedule_minutes(10), card.stability}
        @rating_good ->
          new_s = next_recall_stability(card, rating)
          days = next_interval(new_s)
          {@state_review, days, new_s}
        @rating_easy ->
          new_s = next_recall_stability(card, rating)
          days = next_interval(new_s)
          {@state_review, days, new_s}
      end

    due = DateTime.add(now, scheduled_days * 86400, :second)
    difficulty = clamp_difficulty(next_difficulty(card.difficulty, rating))

    %{card |
      stability: stability,
      difficulty: difficulty,
      due: due,
      scheduled_days: scheduled_days,
      reps: card.reps + 1,
      state: state,
      last_review: now
    }
  end

  # --- Review card review ---

  defp review_review(card, rating, now) do
    difficulty = clamp_difficulty(next_difficulty(card.difficulty, rating))

    {state, stability, scheduled_days, lapses} =
      case rating do
        @rating_again ->
          new_s = next_forget_stability(card, difficulty)
          {@state_relearning, new_s, schedule_minutes(5), card.lapses + 1}
        @rating_hard ->
          new_s = next_recall_stability(card, rating)
          days = next_interval(new_s)
          {@state_review, new_s, days, card.lapses}
        @rating_good ->
          new_s = next_recall_stability(card, rating)
          days = next_interval(new_s)
          {@state_review, new_s, days, card.lapses}
        @rating_easy ->
          new_s = next_recall_stability(card, rating)
          days = next_interval(new_s)
          {@state_review, new_s, days, card.lapses}
      end

    due = DateTime.add(now, scheduled_days * 86400, :second)

    %{card |
      stability: stability,
      difficulty: difficulty,
      due: due,
      scheduled_days: scheduled_days,
      reps: card.reps + 1,
      lapses: lapses,
      state: state,
      last_review: now
    }
  end

  # --- Relearning card review ---

  defp review_relearning(card, rating, now) do
    {state, scheduled_days, stability} =
      case rating do
        @rating_again ->
          {@state_relearning, schedule_minutes(5), card.stability}
        @rating_hard ->
          {@state_relearning, schedule_minutes(10), card.stability}
        @rating_good ->
          new_s = next_recall_stability(card, rating)
          days = next_interval(new_s)
          {@state_review, days, new_s}
        @rating_easy ->
          new_s = next_recall_stability(card, rating)
          days = next_interval(new_s)
          {@state_review, days, new_s}
      end

    due = DateTime.add(now, scheduled_days * 86400, :second)
    difficulty = clamp_difficulty(next_difficulty(card.difficulty, rating))

    %{card |
      stability: stability,
      difficulty: difficulty,
      due: due,
      scheduled_days: scheduled_days,
      reps: card.reps + 1,
      state: state,
      last_review: now
    }
  end

  # --- FSRS formulas ---

  # Initial stability for a new card based on rating (w[0]..w[3])
  defp init_stability(rating) do
    Enum.at(@w, rating - 1)
  end

  # Initial difficulty: D0(G) = w[4] - exp(w[5] * (G - 1)) + 1
  defp init_difficulty(rating) do
    w4 = Enum.at(@w, 4)
    w5 = Enum.at(@w, 5)
    w4 - :math.exp(w5 * (rating - 1)) + 1
  end

  # Next difficulty: D'(D,G) = w[7] * D0(G) + (1 - w[7]) * (D - w[6] * (G - 3))
  defp next_difficulty(d, rating) do
    w6 = Enum.at(@w, 6)
    w7 = Enum.at(@w, 7)
    d0 = init_difficulty(rating)
    w7 * d0 + (1 - w7) * (d - w6 * (rating - 3))
  end

  # Clamp difficulty to [1, 10]
  defp clamp_difficulty(d), do: min(10.0, max(1.0, d))

  # Recall stability formula (for Hard/Good/Easy on Review state)
  # S'_r(D,S,R,G) = S * (e^(w[8]) * (11-D) * S^(-w[9]) * (e^(w[10]*(1-R))-1) * hard_penalty * easy_bonus + 1)
  defp next_recall_stability(card, rating) do
    w8 = Enum.at(@w, 8)
    w9 = Enum.at(@w, 9)
    w10 = Enum.at(@w, 10)
    w15 = Enum.at(@w, 15)
    w16 = Enum.at(@w, 16)

    s = max(card.stability, 0.01)
    d = card.difficulty
    r = retrievability(card)

    hard_penalty = if rating == @rating_hard, do: w15, else: 1.0
    easy_bonus = if rating == @rating_easy, do: w16, else: 1.0

    new_s = s * (:math.exp(w8) * (11 - d) * :math.pow(s, -w9) * (:math.exp(w10 * (1 - r)) - 1) * hard_penalty * easy_bonus + 1)
    max(new_s, 0.01)
  end

  # Forget stability formula (for Again on Review/Relearning)
  # S'_f(D,S,R) = w[11] * D^(-w[12]) * ((S+1)^w[13] - 1) * e^(w[14]*(1-R))
  defp next_forget_stability(card, difficulty) do
    w11 = Enum.at(@w, 11)
    w12 = Enum.at(@w, 12)
    w13 = Enum.at(@w, 13)
    w14 = Enum.at(@w, 14)

    s = max(card.stability, 0.01)
    r = retrievability(card)

    new_s = w11 * :math.pow(difficulty, -w12) * (:math.pow(s + 1, w13) - 1) * :math.exp(w14 * (1 - r))
    max(min(new_s, s), 0.01)
  end

  # Retrievability: R(t,S) = (1 + t/(9*S))^(-1)
  defp retrievability(card) do
    s = max(card.stability, 0.01)
    t = card.elapsed_days
    :math.pow(1 + t / (9 * s), -1)
  end

  # Convert interval to days, enforced by request_retention
  defp next_interval(stability) do
    interval = 9 * stability * (:math.pow(@request_retention, -1) - 1)
    max(1, round(interval))
  end

  # Short intervals expressed as fractions of a day
  defp schedule_minutes(minutes) do
    # Return as fraction of a day for DateTime.add compatibility
    # We use seconds internally via 86400 multiplier in the caller
    minutes / 1440.0
  end

  defp elapsed_since(card, now) do
    case card.last_review do
      nil -> 0
      last ->
        diff = DateTime.diff(now, last, :second)
        max(0, diff / 86400.0)
    end
  end
end
