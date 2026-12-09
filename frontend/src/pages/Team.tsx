import React from "react";
import team from "../data/team.json"; // the normalized JSON we built
import { Instagram, Facebook, Linkedin, Search } from "lucide-react";
import CloudinaryImg from "../../lib/CloudinaryImg";

type Member = {
  id: string;
  name: string;
  photo: string;
  ddayPhoto?: string | null;
  boardRole?: string;
  isBoard: boolean;
  isHead: boolean;
  position: string;
  departments: string[];
  links: {
    instagram?: string | null;
    facebook?: string | null;
    linkedin?: string | null;
  };
};

const ORDERED_FILTERS = [
  "All",
  "Board",
  "Challenge Organizers",
  "Sponsorship",
  "Design and Marketing",
  "Video",
  "PR",
  "Logistics",
  "IT",
  "BBQ",
];

// Board roles are ordered independently of the department filters.
const BOARD_ROLE_ORDER = [
  /^(?:president)(?: of(?: the)? olympics)?$/,
  /^vice president(?: of(?: the)? olympics)?$/,
  /^head of sponsorship$/,
  /^head of (?:design and marketing|marketing)$/,
];

const DEPARTMENT_ORDER = ORDERED_FILTERS.filter(
  (department) => department !== "All" && department !== "Board",
);

function normalizeRole(value?: string): string {
  return (value ?? "")
    .toLowerCase()
    .replace(/[-–—]/g, " ")
    .replace(/&/g, " and ")
    .replace(/\s+/g, " ")
    .trim();
}

function normalizeDepartment(value: string): string {
  const department = normalizeRole(value);
  return department === "marketing" || department === "marketing and design"
    ? "design and marketing"
    : department;
}

function getBoardRank(member: Member): number {
  // Some records store the board title in position instead of boardRole.
  for (const role of [member.boardRole, member.position]) {
    const rank = BOARD_ROLE_ORDER.findIndex((pattern) =>
      pattern.test(normalizeRole(role)),
    );
    if (rank !== -1) return rank;
  }
  return BOARD_ROLE_ORDER.length;
}

function getHeadRank(member: Member): number {
  const position = normalizeRole(member.position);
  const headedDepartment = position.match(/^(?:co )?head of (.+)$/)?.[1];

  // A head can belong to several departments. Prefer their actual head title.
  if (headedDepartment) {
    const rank = DEPARTMENT_ORDER.findIndex(
      (department) =>
        normalizeDepartment(department) ===
        normalizeDepartment(headedDepartment),
    );
    return rank === -1 ? DEPARTMENT_ORDER.length : rank;
  }

  // For generic titles such as "Head of", use the first matching department.
  const departments = (member.departments ?? []).map(normalizeDepartment);
  const rank = DEPARTMENT_ORDER.findIndex((department) =>
    departments.includes(normalizeDepartment(department)),
  );
  return rank === -1 ? DEPARTMENT_ORDER.length : rank;
}

// A member can lead a department through either their board role or position.
function isHeadOfDepartment(member: Member, department: string): boolean {
  if (!member.isHead) return false;

  const target = normalizeDepartment(department);
  return [member.boardRole, member.position].some((role) => {
    const headedDepartment = normalizeRole(role).match(
      /^(?:co )?head of (.+)$/,
    )?.[1];

    return (
      headedDepartment !== undefined &&
      normalizeDepartment(headedDepartment) === target
    );
  });
}

function getMemberRank(member: Member): number {
  if (member.isBoard) return getBoardRank(member);

  const headOffset = BOARD_ROLE_ORDER.length + 1;
  if (member.isHead) return headOffset + getHeadRank(member);

  return headOffset + DEPARTMENT_ORDER.length + 1;
}

// Sort a copy once, preserving JSON order for members with equal rank.
const members = [...(team as Member[])].sort(
  (a, b) => getMemberRank(a) - getMemberRank(b),
);

const chip =
  "inline-flex items-center rounded-full border px-3 py-1.5 text-sm font-medium transition";

// Use identical delivery settings for the visible preview and hover preloading.
const previewImageProps = {
  width: 1200,
  responsiveWidths: [480, 640, 800, 960, 1200, 1440, 1600],
  sizes: "540px",
  loading: "eager" as const,
};

const previewImageClass =
  "absolute inset-0 h-full w-full object-cover scale-[1.68] translate-y-[3%]";

function MemberPreview({
  member,
  thumbnailSrc,
}: {
  member: Member;
  thumbnailSrc: string;
}) {
  const [loaded, setLoaded] = React.useState(false);

  const revealPreview = async (
    event: React.SyntheticEvent<HTMLImageElement>,
  ) => {
    const image = event.currentTarget;
    const source = image.currentSrc;

    // Loading the bytes is not enough: wait until the image is ready to paint.
    try {
      await image.decode();
    } catch {
      // Keep the thumbnail if decoding fails or the source changes mid-load.
      return;
    }

    if (
      image.isConnected &&
      image.currentSrc === source &&
      image.naturalWidth > 0
    ) {
      setLoaded(true);
    }
  };

  return (
    <>
      {/* Keep the thumbnail mounted behind the sharp image to avoid a blank frame. */}
      {thumbnailSrc && (
        <img
          src={thumbnailSrc}
          alt=""
          aria-hidden="true"
          className={previewImageClass}
        />
      )}
      {/* Fade in a fully decoded portrait over the thumbnail, never replacing it. */}
      <div
        className={`absolute inset-0 bg-white transition-opacity duration-150 ease-out motion-reduce:transition-none ${loaded || !thumbnailSrc ? "opacity-100" : "opacity-0"}`}
      >
        <CloudinaryImg
          {...previewImageProps}
          src={member.photo}
          alt={`${member.name} portrait`}
          onLoad={revealPreview}
          className={previewImageClass}
        />
      </div>
    </>
  );
}

const TeamPage: React.FC = () => {
  // UI state
  const [selected, setSelected] = React.useState<Member>(members[0]);
  const [thumbnailSrc, setThumbnailSrc] = React.useState("");
  const [preloadMember, setPreloadMember] = React.useState<Member | null>(null);
  const preloadTimer = React.useRef<ReturnType<typeof setTimeout> | null>(null);

  const cancelPreload = () => {
    if (preloadTimer.current !== null) {
      clearTimeout(preloadTimer.current);
      preloadTimer.current = null;
    }
  };

  const queuePreload = (member: Member) => {
    cancelPreload();
    if (member.id === selected.id) return;
    // Avoid requesting full-size portraits when the pointer simply passes over them.
    preloadTimer.current = setTimeout(() => {
      setPreloadMember(member);
      preloadTimer.current = null;
    }, 120);
  };

  React.useEffect(
    () => () => {
      if (preloadTimer.current !== null) clearTimeout(preloadTimer.current);
    },
    [],
  );

  const [activeDept, setActiveDept] = React.useState<string>("All");
  const [onlyBoard, setOnlyBoard] = React.useState<boolean>(false);
  const [q, setQ] = React.useState("");
  const displayedMembers = members.filter((m) => {
    if (onlyBoard && !m.isBoard) return false;
    if (activeDept !== "All" && !m.departments?.includes(activeDept))
      return false;
    if (q.trim()) {
      const needle = q.toLowerCase();
      const hay =
        `${m.name} ${m.position ?? ""} ${m.boardRole ?? ""} ${m.departments?.join(" ") ?? ""}`.toLowerCase();
      if (!hay.includes(needle)) return false;
    }
    return true;
  });

  // Promote the selected department's heads without disturbing the global order.
  // filter() creates a new array, so this does not mutate the sorted roster.
  if (activeDept !== "All" && !onlyBoard) {
    displayedMembers.sort(
      (a, b) =>
        Number(isHeadOfDepartment(b, activeDept)) -
        Number(isHeadOfDepartment(a, activeDept)),
    );
  }

  return (
    <div className="brand-public min-h-screen bg-white">
      {/* Header */}
      <header className="max-w-7xl mx-auto px-6 pt-10 pb-6">
        <h1 className="text-4xl md:text-5xl font-extrabold tracking-tight text-[color:var(--brand-primary)]">
          Meet the Team
        </h1>
        <p className="mt-2 text-[color:var(--brand-primary)] font-semibold tracking-wide">
          Board & Departments
        </p>
      </header>

      {/* Filter bar */}
      <div className="max-w-7xl mx-auto px-6 mb-6 flex flex-col gap-3">
        <div className="flex flex-wrap gap-2">
          {ORDERED_FILTERS.map((label) => {
            const isAll = label === "All";
            const isBoard = label === "Board";
            const isActive =
              (isAll && !onlyBoard && activeDept === "All") ||
              (isBoard && onlyBoard) ||
              (!isAll && !isBoard && activeDept === label);

            return (
              <button
                key={label}
                onClick={() => {
                  if (isAll) {
                    setActiveDept("All");
                    setOnlyBoard(false);
                  } else if (isBoard) {
                    setOnlyBoard(true);
                    setActiveDept("All");
                  } else {
                    setActiveDept(label);
                    setOnlyBoard(false);
                  }
                }}
                className={`${chip} ${
                  isActive
                    ? "border-[color:var(--brand-primary)] bg-[color:var(--brand-primary)] text-[color:var(--brand-light)]"
                    : "border-gray-300 bg-white text-gray-800 hover:border-[color:var(--brand-primary)]"
                }`}
              >
                {label}
              </button>
            );
          })}
        </div>

        {/* Search */}
        <div className="relative max-w-md">
          <Search
            className="absolute left-3 top-1/2 -translate-y-1/2 text-gray-400"
            size={18}
          />
          <input
            value={q}
            onChange={(e) => setQ(e.target.value)}
            placeholder="Search by name, position, department…"
            className="w-full rounded-xl border border-gray-300 bg-white text-[color:var(--brand-text)] pl-9 pr-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-[color:var(--brand-primary)]"
          />
        </div>
      </div>

      {/* Main two-column layout */}
      <div className="max-w-7xl mx-auto px-6 pb-16 grid grid-cols-1 lg:grid-cols-[1fr_360px] gap-6">
        {/* LEFT: Grid of avatars */}
        <section aria-label="Team members" className="relative">
          <div className="grid grid-cols-4 sm:grid-cols-6 md:grid-cols-8 lg:grid-cols-8 gap-4">
            {displayedMembers.map((m) => {
              const isActive = m.id === selected.id;
              return (
                <button
                  key={m.id}
                  onMouseEnter={() => queuePreload(m)}
                  onMouseLeave={cancelPreload}
                  onFocus={() => queuePreload(m)}
                  onBlur={cancelPreload}
                  onClick={(event) => {
                    const thumbnail = event.currentTarget.querySelector("img");
                    setThumbnailSrc(
                      thumbnail?.complete && thumbnail.naturalWidth
                        ? thumbnail.currentSrc || thumbnail.src
                        : "",
                    );
                    setSelected(m);
                    cancelPreload();
                  }}
                  className={`group relative aspect-square rounded-xl overflow-hidden ring-1 transition
                              ${isActive ? "ring-[color:var(--brand-accent)]" : "ring-black/10 hover:ring-[color:var(--brand-primary)]"}`}
                  aria-label={`Select ${m.name}`}
                >
                  {/* avatar via Cloudinary */}
                  <div className="absolute inset-0 flex items-center justify-center">
                    <CloudinaryImg
                      src={m.photo}
                      alt={m.name}
                      width={320}
                      sizes="(min-width: 1280px) 152px, (min-width: 1024px) calc(20.625vw - 112.2px), (min-width: 768px) calc(20.625vw - 33px), (min-width: 640px) calc(27.5vw - 35.2px), calc(41.25vw - 39.6px)"
                      className="h-full w-full object-cover scale-[1.65] translate-y-[2%]"
                    />
                  </div>

                  {/* subtle name strip on hover/active */}
                  <div
                    className={`absolute z-10 inset-x-0 bottom-0 px-2 py-1 text-[11px] text-black bg-white/80 backdrop-blur
                                ${isActive ? "bg-[color:var(--brand-light)] text-[color:var(--brand-primary)]" : "opacity-0 group-hover:opacity-100"} transition`}
                  >
                    {m.name}
                  </div>
                </button>
              );
            })}
          </div>
        </section>

        {/* RIGHT: Detail panel; text will not overlap image (reserved padding-right) */}
        {/* RIGHT: Detail panel; grid prevents overlap */}
        <aside
          aria-label="Member details"
          className="rounded-2xl ring-1 ring-black/10 bg-gradient-to-b from-white to-[color:var(--brand-light)] p-6 md:p-7"
        >
          {/* 1 column on mobile, 2 columns from md+; fixed image column */}
          <div className="">
            {/* TEXT (left) */}
            <div>
              <h2 className="text-2xl font-extrabold text-[color:var(--brand-primary)] leading-tight">
                {selected.name}
              </h2>

              {(selected.boardRole || selected.position) && (
                <p className="mt-1 text-sm font-semibold text-[color:var(--brand-primary)]">
                  {selected.boardRole
                    ? selected.boardRole +
                      (selected.position ? " & " + selected.position : "")
                    : selected.position
                      ? selected.position
                      : ""}
                </p>
              )}

              {/* {selected.boardRole &&
        selected.position &&
        selected.position !== selected.boardRole && (
          <p className="mt-1 text-sm text-gray-700">{selected.position}</p>
        )} */}

              {selected.departments?.length > 0 && (
                <div className="mt-4 flex flex-wrap gap-2">
                  {selected.departments.map((d) => (
                    <span
                      key={d}
                      className="inline-flex items-center rounded-full border border-[color:var(--brand-light)] bg-[color:var(--brand-light)] px-3 py-1 text-xs font-medium text-[color:var(--brand-primary)]"
                    >
                      {d}
                    </span>
                  ))}
                </div>
              )}

              {(selected.links?.instagram ||
                selected.links?.facebook ||
                selected.links?.linkedin) && (
                <div className="mt-5 flex items-center gap-4 text-[color:var(--brand-primary)]">
                  {selected.links.instagram && (
                    <a
                      href={selected.links.instagram}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="inline-flex items-center gap-1 hover:text-[color:var(--brand-primary)] transition"
                    >
                      <Instagram size={18} />{" "}
                      <span className="text-sm">Instagram</span>
                    </a>
                  )}
                  {selected.links.facebook && (
                    <a
                      href={selected.links.facebook}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="inline-flex items-center gap-1 hover:text-[color:var(--brand-primary)] transition"
                    >
                      <Facebook size={18} />{" "}
                      <span className="text-sm">Facebook</span>
                    </a>
                  )}
                  {selected.links.linkedin && (
                    <a
                      href={selected.links.linkedin}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="inline-flex items-center gap-1 hover:text-[color:var(--brand-primary)] transition"
                    >
                      <Linkedin size={18} />{" "}
                      <span className="text-sm">LinkedIn</span>
                    </a>
                  )}
                </div>
              )}
            </div>

            {/* IMAGE (right) — centered now */}
            <div className="mt-6 flex items-center justify-center">
              <div className="relative aspect-square w-full max-w-[320px] rounded-2xl overflow-hidden ring-2 ring-white shadow-xl bg-white">
                <div className="absolute inset-0 flex items-center justify-center">
                  <MemberPreview
                    key={selected.id}
                    member={selected}
                    thumbnailSrc={thumbnailSrc}
                  />
                </div>
                <div className="absolute inset-0 ring-1 ring-black/10 rounded-2xl pointer-events-none" />
              </div>
            </div>
          </div>
        </aside>

        {/* Warm the browser cache for the next likely selection. */}
        {preloadMember && preloadMember.id !== selected.id && (
          <div className="hidden" aria-hidden="true">
            <CloudinaryImg
              {...previewImageProps}
              src={preloadMember.photo}
              alt=""
            />
          </div>
        )}
      </div>
    </div>
  );
};

export default TeamPage;
