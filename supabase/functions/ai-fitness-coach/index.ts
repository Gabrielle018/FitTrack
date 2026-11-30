const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

function cleanJsonText(text: string): string {
  return text
    .trim()
    .replace(/^```json\s*/i, "")
    .replace(/^```\s*/i, "")
    .replace(/\s*```$/i, "")
    .trim();
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { status: 200, headers: corsHeaders });
  }

  try {
    const apiKey = Deno.env.get("GEMINI_API_KEY");
    if (!apiKey) {
      return new Response(
        JSON.stringify({ error: "GEMINI_API_KEY secret is not configured." }),
        {
          status: 500,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const body = await req.json();
    const question = String(body?.question ?? "").trim();
    const goal = String(body?.goal ?? "Body Recomposition").trim();
    const calories = Number(body?.calories ?? 0);
    const proteinG = Number(body?.proteinG ?? 0);
    const carbsG = Number(body?.carbsG ?? 0);
    const fatG = Number(body?.fatG ?? 0);
    const waterMl = Number(body?.waterMl ?? 0);
    const recentFoods = Array.isArray(body?.recentFoods)
      ? body.recentFoods.slice(0, 8).join(", ")
      : "";

    if (!question) {
      return new Response(
        JSON.stringify({ error: "Please enter a question or pick a prompt." }),
        {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const prompt = [
      "You are FitTrack AI Coach, a concise, practical strength training and nutrition coach in the Philippines.",
      "Give direct, evidence-based fitness and macro advice tailored to Filipino food staples (eggs, chicken breast, tokwa, canned tuna, fish, rice, monggo) and gym hypertrophy/strength training (Upper/Lower split, compound lifts).",
      `User Goal: ${goal}`,
      `Today's Logged Intake: ${calories.toFixed(0)} kcal | ${proteinG.toFixed(1)}g Protein | ${carbsG.toFixed(1)}g Carbs | ${fatG.toFixed(1)}g Fat | ${waterMl} ml Water`,
      recentFoods ? `Logged Foods Today: ${recentFoods}` : "",
      `User Request: ${question}`,
    ]
      .filter(Boolean)
      .join("\n");

    const requestBody = JSON.stringify({
      contents: [{ parts: [{ text: prompt }] }],
      generationConfig: {
        temperature: 0.4,
        maxOutputTokens: 700,
        responseMimeType: "application/json",
        responseSchema: {
          type: "OBJECT",
          properties: {
            headline: { type: "STRING" },
            summary: { type: "STRING" },
            action_items: {
              type: "ARRAY",
              items: { type: "STRING" },
            },
            macro_focus: { type: "STRING" },
          },
          required: ["headline", "summary", "action_items", "macro_focus"],
        },
      },
    });

   const endpoint = new URL(
  "/v1beta/models/gemini-3.8-flash:generateContent",
  "https://generativelanguage.googleapis.com",
);
endpoint.searchParams.set("key", apiKey);

const res = await fetch(endpoint.toString(), {
  method: "POST",
  headers: { "Content-Type": "application/json" },
  body: requestBody,
});

    const rawText = await res.text();
    if (!rawText.trim()) {
      return new Response(
        JSON.stringify({ error: "Empty response from Gemini API." }),
        {
          status: 502,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const json = JSON.parse(rawText);
    if (!res.ok) {
      return new Response(
        JSON.stringify({
          error: json?.error?.message ?? `Gemini API error (${res.status})`,
        }),
        {
          status: res.status,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const contentText = cleanJsonText(
      json?.candidates?.[0]?.content?.parts?.[0]?.text ?? "",
    );
    const parsed = JSON.parse(contentText);

    return new Response(
      JSON.stringify({
        headline: String(parsed.headline ?? "Coach Recommendation"),
        summary: String(parsed.summary ?? ""),
        actionItems: Array.isArray(parsed.action_items)
          ? parsed.action_items.map((e: unknown) => String(e))
          : [],
        macroFocus: String(parsed.macro_focus ?? ""),
      }),
      {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  } catch (err) {
    return new Response(
      JSON.stringify({
        error: err instanceof Error ? err.message : "AI Coach request failed.",
      }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }
});