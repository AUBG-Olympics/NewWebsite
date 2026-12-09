import { API_BASE_URL } from "../util/api";
import React, { useEffect, useState } from "react";
import { useNavigate, useParams } from "react-router-dom";



interface Event {
  id: number;
  name: string;
  whatsapp_link?: string | null;
}

const RegistrationSuccessPage: React.FC = () => {
  const { eventId } = useParams<{ eventId: string }>();
  const navigate = useNavigate();

  const [event, setEvent] = useState<Event | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    const load = async () => {
      try {
        if (!eventId) {
          setError("Event ID is missing");
          return;
        }

        const response = await fetch(`${API_BASE_URL}/api/events/`);
        if (!response.ok) throw new Error("Failed to fetch events");

        const events: Event[] = await response.json();
        const found = events.find((e) => e.id === parseInt(eventId, 10));
        if (!found) throw new Error("Event not found");
        setEvent(found);
      } catch (e) {
        setError(e instanceof Error ? e.message : "Failed to load event");
      } finally {
        setLoading(false);
      }
    };

    load();
  }, [eventId]);

  if (loading) {
    return (
      <section className="min-h-screen brand-public bg-gradient-to-b from-[color:var(--brand-form-wash)] via-[color:var(--brand-light)] to-[color:var(--brand-form-tint)] flex items-center justify-center">
        <p className="text-[color:var(--brand-primary)] text-lg">Loading...</p>
      </section>
    );
  }

  if (error || !event) {
    return (
      <section className="min-h-screen brand-public bg-gradient-to-b from-[color:var(--brand-form-wash)] via-[color:var(--brand-light)] to-[color:var(--brand-form-tint)] flex items-center justify-center">
        <div className="text-center text-[color:var(--brand-primary)] bg-white p-6 rounded-lg shadow-md">
          <p className="text-lg mb-4">{error || "Event not found"}</p>
          <button
            onClick={() => navigate("/dday")}
            className="px-6 py-2 bg-white text-[color:var(--brand-primary)] rounded-lg hover:bg-[color:var(--brand-form-tint)] transition-colors font-semibold"
          >
            Back to D-Day
          </button>
        </div>
      </section>
    );
  }

  const link = event.whatsapp_link || "";

  return (
    <section className="min-h-screen brand-public bg-gradient-to-b from-[color:var(--brand-form-wash)] via-[color:var(--brand-light)] to-[color:var(--brand-form-tint)]">
      <div className="container mx-auto px-4 py-12 flex flex-col items-center">
        <div className="max-w-3xl w-full bg-white/90 border-4 border-[color:var(--brand-primary)] rounded-3xl shadow-[12px_12px_0px_0px_rgba(0,0,0,0.2)] p-8 md:p-12 text-center">
          <h2 className="text-3xl md:text-4xl text-green-700 font-bold mb-6">
            Registration successful
          </h2>

          <p className="text-[color:var(--brand-primary)] text-base md:text-lg">
            Registration successful, please join the whatsapp group:{" "}
            {link ? (
              <a
                href={link}
                target="_blank"
                rel="noreferrer"
                className="text-[color:var(--brand-primary)] underline break-all"
              >
                {link}
              </a>
            ) : (
              <span>(no WhatsApp link provided)</span>
            )}
          </p>

          <button
            onClick={() => navigate("/dday")}
            className="mt-8 px-6 py-3 bg-[color:var(--brand-primary)] text-[color:var(--brand-light)] font-bold uppercase tracking-wide rounded-xl border-2 border-[color:var(--brand-primary)] shadow-[6px_6px_0px_0px_rgba(0,0,0,0.2)] transition hover:bg-[color:var(--brand-primary-dark)]"
          >
            sign up for another sport
          </button>
        </div>
      </div>
    </section>
  );
};

export default RegistrationSuccessPage;

