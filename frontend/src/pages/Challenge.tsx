import { API_BASE_URL } from "../util/api";
import type { Division } from "../types/divisions";
import React, { useEffect, useState } from "react";
import CustomizableForm from "../components/CustomizableForm";



interface Event {
  divisions: Division[];
  id: number;
  name: string;
  description?: string;
  date?: string;
  is_current: boolean;
}

const ChallengePage: React.FC = () => {
  const [event, setEvent] = useState<Event | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [isFull, setIsFull] = useState(false);
  const [capacityInfo, setCapacityInfo] = useState<any | null>(null);

  useEffect(() => {
    const fetchCurrentEvent = async () => {
      try {
        const response = await fetch(`${API_BASE_URL}/api/events/`);
        if (!response.ok) {
          throw new Error("Failed to fetch events");
        }
        const events: Event[] = await response.json();
        const currentEvent = events.find((e) => e.is_current);

        if (!currentEvent) {
          setError("No active event found. Please check back later.");
          return;
        }

        setEvent(currentEvent);

        // Always check capacity when page is opened (before showing form)
        try {
          const sportParam = encodeURIComponent(currentEvent.name);
          const capRes = await fetch(
            `${API_BASE_URL}/api/forms/capacity/${currentEvent.id}?sport=${sportParam}`,
          );
          if (capRes.ok) {
            const data = await capRes.json();
            setIsFull(Boolean(data.full));
            setCapacityInfo(data);
          }
        } catch (e) {
          console.error("Failed to fetch capacity status", e);
        }
      } catch (err) {
        console.error("Error fetching current event:", err);
        setError(err instanceof Error ? err.message : "Failed to load event");
      } finally {
        setLoading(false);
      }
    };

    fetchCurrentEvent();
  }, []);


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
        <div className="text-center text-[color:var(--brand-primary)]">
          <p className="text-lg mb-2">
            {error || "No event found. Please contact an administrator."}
          </p>
        </div>
      </section>
    );
  }

  const isWaitlist = Boolean(capacityInfo?.waitlist);

  return (
    <section className="min-h-screen brand-public bg-gradient-to-b from-[color:var(--brand-form-wash)] via-[color:var(--brand-light)] to-[color:var(--brand-form-tint)]">
      {isFull && !isWaitlist ? (
        <div className="w-full flex justify-center py-16 px-4">
          <div className="max-w-3xl w-full bg-white/90 border-4 border-red-500 rounded-3xl shadow-[12px_12px_0px_0px_rgba(0,0,0,0.2)] p-8 md:p-12 text-center">
            <h2 className="text-2xl md:text-3xl font-bold text-red-600 mb-4">
              The cap has already been filled
            </h2>
            <p className="text-[color:var(--brand-primary)]">
              Registration for this event is no longer available.
            </p>
          </div>
        </div>
      ) : (
        <>
          {isWaitlist ? (
            <div className="w-full flex justify-center pt-10 px-4">
              <div className="max-w-3xl w-full bg-white/90 border-4 border-orange-500 rounded-3xl shadow-[12px_12px_0px_0px_rgba(0,0,0,0.2)] p-6 md:p-8 text-center">
                <h2 className="text-xl md:text-2xl font-bold text-orange-700 mb-2">
                  Cap filled — you are signing up for the waitlist
                </h2>
                <p className="text-[color:var(--brand-primary)]">
                  Please submit the form below to join the waitlist.
                </p>
              </div>
            </div>
          ) : null}
          <CustomizableForm
            divisions={event.divisions}

            eventId={event.id}
            sport={event.name}
            description={event.description || ""}

            capacityInfo={capacityInfo}
          />
        </>
      )}
    </section>
  );
};

export default ChallengePage;

