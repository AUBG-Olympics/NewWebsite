import { useEffect } from "react";

const IS_STAGING = import.meta.env.VITE_APP_ENV === "staging";

export default function StagingBanner() {
  useEffect(() => {
    if (IS_STAGING && !document.title.startsWith("[STAGING]")) {
      document.title = `[STAGING] ${document.title}`;
    }
  }, []);

  if (!IS_STAGING) return null;

  return (
    <div
      role="status"
      style={{
        position: "sticky",
        top: 0,
        zIndex: 9999,
        padding: "6px 12px",
        textAlign: "center",
        fontSize: "14px",
        fontWeight: 600,
        color: "#1a1a1a",
        background:
          "repeating-linear-gradient(45deg, #ffd43b, #ffd43b 12px, #fcc419 12px, #fcc419 24px)",
      }}
    >
      ⚠ Staging environment: test data only. Changes here don't affect
      aubgolympics.com.
    </div>
  );
}
