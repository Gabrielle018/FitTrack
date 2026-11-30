const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

const sleep = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms));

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

    let body: {
      imageBase64?: string;
      mimeType?: string;
      mealContext?: string;
    } | null = null;

    try {
      body = await req.json();
    } catch {
      return new Response(
        JSON.stringify({ error: "Invalid request JSON body." }),
        {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const rawBase64 = (body?.imageBase64 ?? "").trim();
    const mimeType = (body?.mimeType ?? "image/jpeg").trim() || "image/jpeg";
    const mealContext = (body?.mealContext ?? "").trim();
    body = null;

    if (!rawBase64) {
      return new Response(
        JSON.stringify({ error: "imageBase64 is required." }),
        {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    if (rawBase64.length > 4_000_000) {
      return new Response(
        JSON.stringify({
          error: "Photo is too large for fast scan. Use a smaller photo (< 3 MB).",
        }),
        {
          status: 413,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const commaIdx = rawBase64.indexOf(",");
    const cleanBase64 =
      commaIdx !== -1 ? rawBase64.slice(commaIdx + 1).trim() : rawBase64;

    const prompt = [
      "Estimate calories and macros (protein_g, carbs_g, fat_g) for the visible meal portion, including Pinoy dishes (silog, adobo, sinigang, rice, chicken, fish) and cooking oil.",
      "List item portions briefly in `breakdown` and total them in the macro fields.",
      mealContext ? `Note: ${mealContext}` : "",
    ]
      .filter(Boolean)
      .join(" ");

    const requestBody = JSON.stringify({
      contents: [
        {
          parts: [
            { text: prompt },
            {
              inline_data: {
                mime_type: mimeType,
                data: cleanBase64,
              },
            },
          ],
        },
      ],
      generationConfig: {
        temperature: 0.2,
        maxOutputTokens: 1024,
        responseMimeType: "application/json",
        responseSchema: {
          type: "OBJECT",
          properties: {
            food_name: { type: "STRING" },
            calories: { type: "NUMBER" },
            protein_g: { type: "NUMBER" },
            carbs_g: { type: "NUMBER" },
            fat_g: { type: "NUMBER" },
            breakdown: { type: "STRING" },
          },
          required: [
            "food_name",
            "calories",
            "protein_g",
            "carbs_g",
            "fat_g",
            "breakdown",
          ],
        },
      },
    });

    const candidates = ["gemini-3.8-flash"];

    let lastError = "Gemini servers are busy right now. Please try again.";
    let lastStatus = 503;

    for (const model of candidates) {
      for (let attempt = 0; attempt < 2; attempt++) {
        const url =
          "https://generativelanguage.googleapis.com/v1beta/models/" +
          model +
          ":generateContent?key=" +
          encodeURIComponent(apiKey);

        const res = await fetch(url, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: requestBody,
        });

        const rawResponseText = await res.text();
        if (!rawResponseText.trim()) {
          lastStatus = res.ok ? 502 : res.status;
          lastError = "Empty response from Gemini API.";
          await sleep(400);
          continue;
        }

        let json: Record<string, unknown>;
        try {
          json = JSON.parse(rawResponseText);
        } catch {
          lastStatus = 502;
          lastError = "Invalid JSON returned by Gemini API.";
          await sleep(400);
          continue;
        }

        if (!res.ok) {
          const errObj = json?.error as { message?: string } | undefined;
          lastStatus = res.status;
          lastError = errObj?.message ?? `Gemini API error (${res.status}).`;

          if (res.status === 404) break;
          if (res.status === 503 || res.status === 429) {
            await sleep(400 * (attempt + 1));
            continue;
          }
          break;
        }

        const candidatesArr = json?.candidates as
          | Array<{ content?: { parts?: Array<{ text?: string }> } }>
          | undefined;
        const rawText = cleanJsonText(
          candidatesArr?.[0]?.content?.parts?.[0]?.text ?? "",
        );

        if (!rawText) {
          lastStatus = 502;
          lastError = "Model returned empty content.";
          await sleep(400);
          continue;
        }

        try {
          const parsed = JSON.parse(rawText);
          return new Response(
            JSON.stringify({
              foodName: String(parsed.food_name ?? "Scanned Meal"),
              calories: Number(parsed.calories ?? 0),
              proteinG: Number(parsed.protein_g ?? 0),
              carbsG: Number(parsed.carbs_g ?? 0),
              fatG: Number(parsed.fat_g ?? 0),
              breakdown: String(parsed.breakdown ?? ""),
            }),
            {
              status: 200,
              headers: { ...corsHeaders, "Content-Type": "application/json" },
            },
          );
        } catch {
          lastStatus = 502;
          lastError = "Could not parse nutrition JSON from model output.";
          await sleep(400);
          continue;
        }
      }
    }

    return new Response(JSON.stringify({ error: lastError }), {
      status: lastStatus,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (err) {
    return new Response(
      JSON.stringify({
        error: err instanceof Error ? err.message : "Failed to analyze photo.",
      }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }
});