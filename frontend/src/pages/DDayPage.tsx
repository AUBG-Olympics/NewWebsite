import { API_BASE_URL } from "../util/api";
import React, { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";



interface Event {
  id: number;
  name: string;
  description?: string;
  date?: string;
  whatsapp_link?: string | null;
  is_current: boolean;
}

const DDayPage: React.FC = () => {
  const [events, setEvents] = useState<Event[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [capacityByEventId, setCapacityByEventId] = useState<Record<number, any>>({});
  const navigate = useNavigate();

  useEffect(() => {
    const fetchEvents = async () => {
      try {
        const response = await fetch(`${API_BASE_URL}/api/events/`);
        if (!response.ok) {
          throw new Error("Failed to fetch events");
        }
        const eventsData: Event[] = await response.json();
        setEvents(eventsData);

        // Fetch capacity info for each event so we can show FULL / WAITLIST badges.
        try {
          const pairs = await Promise.all(
            eventsData.map(async (e) => {
              try {
                const sportParam = encodeURIComponent(e.name);
                const capRes = await fetch(
                  `${API_BASE_URL}/api/forms/capacity/${e.id}?sport=${sportParam}`,
                );
                if (!capRes.ok) return [e.id, null] as const;
                const data = await capRes.json();
                return [e.id, data] as const;
              } catch {
                return [e.id, null] as const;
              }
            }),
          );

          const next: Record<number, any> = {};
          for (const [id, cap] of pairs) next[id] = cap;
          setCapacityByEventId(next);
        } catch {
          // Ignore capacity errors; page still works.
        }
      } catch (err) {
        console.error("Error fetching events:", err);
        setError(err instanceof Error ? err.message : "Failed to load events");
      } finally {
        setLoading(false);
      }
    };

    fetchEvents();
  }, []);

  const handleEventClick = (eventId: number) => {
    navigate(`/dday/signup/${eventId}`);
  };

  if (loading) {
    return (
      <section className="min-h-screen brand-public bg-gradient-to-b from-[color:var(--brand-form-wash)] via-[color:var(--brand-light)] to-[color:var(--brand-form-tint)] flex items-center justify-center">
        <p className="text-[color:var(--brand-primary)] text-lg">Loading events...</p>
      </section>
    );
  }

  if (error) {
    return (
      <section className="min-h-screen brand-public bg-gradient-to-b from-[color:var(--brand-form-wash)] via-[color:var(--brand-light)] to-[color:var(--brand-form-tint)] flex items-center justify-center">
        <div className="text-center text-[color:var(--brand-primary)]">
          <p className="text-lg mb-2">{error}</p>
        </div>
      </section>
    );
  }

  return (
    <section className="min-h-screen brand-public bg-gradient-to-b from-[color:var(--brand-form-wash)] via-[color:var(--brand-light)] to-[color:var(--brand-form-tint)] py-16 px-4">
      <div className="max-w-7xl mx-auto">
        <div className="text-center mb-12">
          <h1
            className="text-5xl md:text-6xl text-[color:var(--brand-primary)] mb-4"
            style={{ fontFamily: "'Permanent Marker', cursive" }}
          >
            D-DAY Events
          </h1>
          <p className="text-[color:var(--brand-primary)] text-lg" style={{ fontFamily: "'Lato', sans-serif" }}>
            Choose an event to register
          </p>
          <button
            type="button"
            onClick={() => navigate("/dday/schedule")}
            className="mt-6 inline-flex items-center gap-2 rounded-xl border-2 border-[color:var(--brand-primary)] bg-white px-5 py-2.5 text-[color:var(--brand-primary)] font-semibold hover:bg-[color:var(--brand-form-tint)] transition-colors"
          >
            View Schedule
          </button>
        </div>

        {events.length === 0 ? (
          <div className="text-center text-[color:var(--brand-primary)] py-12">
            <p className="text-lg">No events available at this time.</p>
          </div>
        ) : (
          <>
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-6">
            {events.map((event) => (
              (() => {
                const cap = capacityByEventId[event.id];
                const showWaitlist = Boolean(cap?.waitlist);
                const showFull = Boolean(cap?.full) && !showWaitlist;
                return (
              <button
                key={event.id}
                onClick={() => handleEventClick(event.id)}
                className="group relative bg-white rounded-xl shadow-lg hover:shadow-xl transition-all duration-300 transform hover:-translate-y-2 p-6 text-left border-4 border-[color:var(--brand-primary)] hover:border-[color:var(--brand-accent)]"
              >
                <div className="flex flex-col h-full">
                  {showWaitlist ? (
                    <span className="absolute top-4 right-4 rounded-full bg-orange-500 text-white text-xs font-bold px-3 py-1 border-2 border-[color:var(--brand-primary)]">
                      WAITLIST
                    </span>
                  ) : showFull ? (
                    <span className="absolute top-4 right-4 rounded-full bg-red-500 text-white text-xs font-bold px-3 py-1 border-2 border-[color:var(--brand-primary)]">
                      FULL
                    </span>
                  ) : null}
                  <h3
                    className="text-2xl font-bold text-[color:var(--brand-primary)] mb-3 group-hover:text-[color:var(--brand-primary-dark)] transition-colors"
                    style={{ fontFamily: "'Permanent Marker', cursive" }}
                  >
                    {event.name}
                  </h3>
                  {event.date && (
                    <p className="text-[color:var(--brand-primary)] text-xs mb-2" style={{ fontFamily: "'Lato', sans-serif" }}>
                      📅 {new Date(event.date).toLocaleDateString()}
                    </p>
                  )}
                  <div className="mt-auto pt-4 border-t border-gray-200">
                    <span className="text-[color:var(--brand-primary)] font-semibold text-sm group-hover:text-[color:var(--brand-primary-dark)] transition-colors">
                      {showWaitlist ? "Join waitlist →" : showFull ? "Event full →" : "Click to Register →"}
                    </span>
                  </div>
                </div>
              </button>
                );
              })()
            ))}
            </div>
          </>
        )}
      </div>
    </section>
  );
};

export default DDayPage;
