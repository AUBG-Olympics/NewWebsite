import React, { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import { Pencil, Trash2, Search, X } from "lucide-react";
import { API_BASE_URL, apiFetch } from "../../util/auth";
import CloudinaryImg from "../../../lib/CloudinaryImg";
import team from "../../data/team.json";

// Temporary development setting.
// Change to false when the Crew API is available.
const USE_LOCAL_DATA = import.meta.env.DEV && true;

type CrewMember = {
  id: string | number;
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

type CrewDraft = Omit<CrewMember, "id">;

const DEPARTMENTS = [
  "Challenge Organizers",
  "Sponsorship",
  "Design and Marketing",
  "Video",
  "PR",
  "Logistics",
  "IT",
  "BBQ",
];

const emptyMember: CrewDraft = {
  name: "",
  photo: "",
  ddayPhoto: "",
  boardRole: "",
  isBoard: false,
  isHead: false,
  position: "",
  departments: [],
  links: {
    instagram: "",
    facebook: "",
    linkedin: "",
  },
};

const CrewAdmin: React.FC = () => {
  const navigate = useNavigate();

  // Crew members
  const [members, setMembers] = useState<CrewMember[]>([]);

  // Loading and messages
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [formError, setFormError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);

  // Search and filtering
  const [search, setSearch] = useState("");
  const [departmentFilter, setDepartmentFilter] = useState("All");

  // Add and edit form
  const [showForm, setShowForm] = useState(false);
  const [editingMember, setEditingMember] =
    useState<CrewMember | null>(null);

  const [draft, setDraft] = useState<CrewDraft>(emptyMember);

  // Load crew members
  const loadMembers = async () => {
    try {
      setLoading(true);
      setError(null);

      if (USE_LOCAL_DATA) {
        setMembers(team);
        return;
      }

      const response = await apiFetch(
        `${API_BASE_URL}/api/crew/`,
        { credentials: "include" }
      );

      if (!response.ok) {
        throw new Error("Failed to load crew members.");
      }

      const data: CrewMember[] = await response.json();

      if (!Array.isArray(data)) {
        throw new Error("Unexpected crew data format.");
      }

      setMembers(data);
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : "Something went wrong while loading crew members."
      );
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    void loadMembers();
  }, []);

  // Open the add member form
  const openAddForm = () => {
    setEditingMember(null);
    setDraft(emptyMember);
    setFormError(null);
    setSuccess(null);
    setError(null);
    setShowForm(true);
  };

  // Open the edit member form
  const openEditForm = (member: CrewMember) => {
    setEditingMember(member);

    setDraft({
      name: member.name,
      photo: member.photo,
      ddayPhoto: member.ddayPhoto ?? "",
      boardRole: member.boardRole ?? "",
      isBoard: member.isBoard,
      isHead: member.isHead,
      position: member.position ?? "",
      departments: [...member.departments],
      links: {
        instagram: member.links?.instagram?.trim() ?? "",
        facebook: member.links?.facebook?.trim() ?? "",
        linkedin: member.links?.linkedin?.trim() ?? "",
      },
    });

    setFormError(null);
    setSuccess(null);
    setError(null);
    setShowForm(true);
  };

  // Close the form
  const closeForm = () => {
    setShowForm(false);
    setEditingMember(null);
    setDraft(emptyMember);
    setFormError(null);
  };

  // Select or remove a department
  const toggleDepartment = (department: string) => {
    setDraft((previous) => ({
      ...previous,
      departments: previous.departments.includes(department)
        ? previous.departments.filter((d) => d !== department)
        : [...previous.departments, department],
    }));
  };

  // Validate Cloudinary URLs
  const isCloudinaryUrl = (value: string) => {
    try {
      const url = new URL(value.trim());

      return (
        url.protocol === "https:" &&
        url.hostname === "res.cloudinary.com" &&
        /^\/[^/]+\/image\/upload\/.+/.test(url.pathname)
      );
    } catch {
      return false;
    }
  };

  // Allow existing relative Cloudinary paths while editing
  const isExistingPhoto = (value: string) => {
    return (
      editingMember !== null &&
      value === editingMember.photo &&
      value.startsWith("/") &&
      !value.startsWith("//")
    );
  };

  // Validate social media URLs
  const isValidUrl = (value: string) => {
    try {
      const url = new URL(value.trim());

      return url.protocol === "https:" || url.protocol === "http:";
    } catch {
      return false;
    }
  };

  // Validate the form
  const validateForm = (): string | null => {
    if (!draft.name.trim()) {
      return "Please enter the member's name.";
    }

    if (!draft.photo.trim()) {
      return "Please enter a profile picture URL.";
    }

    if (!isCloudinaryUrl(draft.photo) && !isExistingPhoto(draft.photo)) {
      return "Please enter a valid Cloudinary image URL.";
    }

    if (
      draft.ddayPhoto?.trim() &&
      !isCloudinaryUrl(draft.ddayPhoto) &&
      !(
        draft.ddayPhoto === editingMember?.ddayPhoto &&
        draft.ddayPhoto.startsWith("/") &&
        !draft.ddayPhoto.startsWith("//")
      )
    ) {
      return "Please enter a valid Cloudinary D-Day picture URL.";
    }

    if (draft.departments.length === 0 && !draft.isBoard) {
      return "Please select at least one department.";
    }

    if (draft.isBoard && !draft.boardRole?.trim()) {
      return "Please enter the board role.";
    }

    if (draft.isHead && !draft.position.trim()) {
      return "Please enter the department head's position.";
    }

    if (
      draft.links.instagram?.trim() &&
      !isValidUrl(draft.links.instagram)
    ) {
      return "Please enter a valid Instagram URL.";
    }

    if (
      draft.links.facebook?.trim() &&
      !isValidUrl(draft.links.facebook)
    ) {
      return "Please enter a valid Facebook URL.";
    }

    if (
      draft.links.linkedin?.trim() &&
      !isValidUrl(draft.links.linkedin)
    ) {
      return "Please enter a valid LinkedIn URL.";
    }

    return null;
  };

  // Add or update a crew member
  const saveMember = async (
    event: React.FormEvent<HTMLFormElement>
  ) => {
    event.preventDefault();

    if (saving) return;

    const validationError = validateForm();

    if (validationError) {
      setFormError(validationError);
      return;
    }

    const memberData: CrewDraft = {
      ...draft,
      name: draft.name.trim(),
      photo: draft.photo.trim(),
      ddayPhoto: draft.ddayPhoto?.trim() ?? "",
      boardRole: draft.isBoard ? draft.boardRole?.trim() : "",
      position: draft.position.trim(),
      departments: draft.isBoard
        ? [...new Set(["Board", ...draft.departments])]
        : draft.departments.filter((d) => d !== "Board"),
      links: {
        instagram: draft.links.instagram?.trim() ?? "",
        facebook: draft.links.facebook?.trim() ?? "",
        linkedin: draft.links.linkedin?.trim() ?? "",
      },
    };

    try {
      setSaving(true);
      setFormError(null);
      setError(null);

      if (USE_LOCAL_DATA) {
        if (editingMember) {
          setMembers((previous) =>
            previous.map((member) =>
              member.id === editingMember.id
                ? { ...memberData, id: editingMember.id }
                : member
            )
          );
        } else {
          const newMember: CrewMember = {
            ...memberData,
            id: crypto.randomUUID(),
          };

          setMembers((previous) => [...previous, newMember]);
        }
      } else {
        const url = editingMember
          ? `${API_BASE_URL}/api/crew/${encodeURIComponent(
              editingMember.id
            )}`
          : `${API_BASE_URL}/api/crew/`;

        const response = await apiFetch(url, {
          method: editingMember ? "PUT" : "POST",
          credentials: "include",
          body: JSON.stringify(memberData),
        });

        if (!response.ok) {
          throw new Error("Failed to save crew member.");
        }

        await loadMembers();
      }

      setSuccess(
        editingMember
          ? "Crew member updated successfully."
          : "Crew member added successfully."
      );

      closeForm();
    } catch (err) {
      setFormError(
        err instanceof Error
          ? err.message
          : "An error occurred while saving."
      );
    } finally {
      setSaving(false);
    }
  };

  // Delete a crew member
  const deleteMember = async (member: CrewMember) => {
    if (saving) return;

    const confirmed = window.confirm(
      `Are you sure you want to delete ${member.name}?`
    );

    if (!confirmed) return;

    try {
      setSaving(true);
      setError(null);
      setSuccess(null);

      if (USE_LOCAL_DATA) {
        setMembers((previous) =>
          previous.filter((item) => item.id !== member.id)
        );
      } else {
        const response = await apiFetch(
          `${API_BASE_URL}/api/crew/${encodeURIComponent(member.id)}`,
          {
            method: "DELETE",
            credentials: "include",
          }
        );

        if (!response.ok) {
          throw new Error("Failed to delete crew member.");
        }

        await loadMembers();
      }

      setSuccess("Crew member deleted successfully.");
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : "An error occurred while deleting."
      );
    } finally {
      setSaving(false);
    }
  };

  // Search and filter members
  const filteredMembers = members.filter((member) => {
    const matchesSearch = member.name
      .toLowerCase()
      .includes(search.trim().toLowerCase());

    const matchesDepartment =
      departmentFilter === "All" ||
      (departmentFilter === "Board"
        ? member.isBoard
        : member.departments.includes(departmentFilter));

    return matchesSearch && matchesDepartment;
  });

  // Shared styling
  const inputStyle =
    "w-full border-2 border-gray-300 rounded-xl px-4 py-3 " +
    "focus:outline-none focus:border-[color:var(--brand-primary)]";

  const primaryButton =
    "px-6 py-3 bg-[color:var(--brand-primary)] text-white " +
    "font-bold rounded-xl border-2 border-[color:var(--brand-primary)] " +
    "shadow-[4px_4px_0px_0px_rgba(0,0,0,0.2)] " +
    "hover:bg-[color:var(--brand-primary-dark)] transition " +
    "disabled:opacity-50 disabled:cursor-not-allowed";

  return (
    <div
      className="min-h-screen brand-public bg-gradient-to-b from-[color:var(--brand-form-tint)] to-[color:var(--brand-light)] py-16 px-4"
      style={{ fontFamily: "'Lato', sans-serif" }}
    >
      <div className="max-w-6xl mx-auto">
        {/* Back button */}
        <button
          onClick={() => navigate("/admin")}
          className="mb-6 px-4 py-2 bg-white text-[color:var(--brand-primary)] rounded-lg hover:bg-[color:var(--brand-form-tint)] font-semibold transition-colors"
        >
          ← Back to Admin Panel
        </button>

        {/* Main content */}
        <div className="bg-white/90 border-4 border-[color:var(--brand-primary)] rounded-3xl shadow-[12px_12px_0px_0px_rgba(0,0,0,0.2)] p-6 md:p-12">
          {/* Page heading */}
          <div className="flex flex-col gap-4 md:flex-row md:justify-between md:items-center mb-8">
            <h1
              className="text-4xl md:text-5xl text-[color:var(--brand-primary)]"
              style={{ fontFamily: "'Permanent Marker', cursive" }}
            >
              Crew Management
            </h1>

            <button
              onClick={openAddForm}
              disabled={loading || saving}
              className={primaryButton}
            >
              + Add Member
            </button>
          </div>

          {/* Temporary development message */}
          {USE_LOCAL_DATA && (
            <div className="mb-6 p-4 bg-yellow-50 border border-yellow-300 rounded-xl text-yellow-800">
              Development mode: Changes are temporary and will reset
              when the page is refreshed.
            </div>
          )}

          {/* Error message */}
          {error && (
            <div
              role="alert"
              className="mb-6 p-4 bg-red-100 text-red-700 rounded-xl"
            >
              {error}

              <button
                onClick={() => void loadMembers()}
                className="ml-3 font-bold underline"
              >
                Retry
              </button>
            </div>
          )}

          {/* Success message */}
          {success && (
            <div
              role="status"
              className="mb-6 p-4 bg-green-100 text-green-700 rounded-xl"
            >
              {success}
            </div>
          )}

          {/* Search and department filter */}
          <div className="flex flex-col md:flex-row gap-4 mb-6">
            <div className="relative flex-1">
              <Search
                size={20}
                className="absolute left-3 top-4 text-gray-400"
              />

              <input
                type="text"
                placeholder="Search crew members..."
                aria-label="Search crew members"
                value={search}
                onChange={(event) => setSearch(event.target.value)}
                className={`${inputStyle} pl-11`}
              />
            </div>

            <select
              aria-label="Filter by department"
              value={departmentFilter}
              onChange={(event) =>
                setDepartmentFilter(event.target.value)
              }
              className="border-2 border-gray-300 rounded-xl px-4 py-3 bg-white"
            >
              <option value="All">All Departments</option>
              <option value="Board">Board</option>

              {DEPARTMENTS.map((department) => (
                <option key={department} value={department}>
                  {department}
                </option>
              ))}
            </select>
          </div>

          {/* Number of members */}
          <p className="mb-4 text-gray-600 font-semibold">
            Showing {filteredMembers.length} of {members.length} members
          </p>

          {/* Loading state */}
          {loading ? (
            <p className="text-[color:var(--brand-primary)] py-8">
              Loading crew members...
            </p>
          ) : filteredMembers.length === 0 ? (
            <p className="text-center text-gray-500 py-10">
              No crew members found.
            </p>
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left">
                <thead>
                  <tr className="bg-[color:var(--brand-primary)] text-white">
                    <th className="p-4 rounded-tl-xl">Photo</th>
                    <th className="p-4">Name</th>
                    <th className="p-4">Departments</th>
                    <th className="p-4">Position</th>
                    <th className="p-4 rounded-tr-xl">Actions</th>
                  </tr>
                </thead>

                <tbody>
                  {filteredMembers.map((member) => (
                    <tr
                      key={member.id}
                      className="border-b border-gray-200 hover:bg-[color:var(--brand-form-tint)] transition-colors"
                    >
                      {/* Profile picture */}
                      <td className="p-4">
                        <div className="w-16 h-16 rounded-full overflow-hidden bg-gray-100 border-2 border-[color:var(--brand-primary)]">
                          <CloudinaryImg
                            src={member.photo}
                            alt={member.name}
                            width={160}
                            className="w-full h-full object-cover"
                          />
                        </div>
                      </td>

                      {/* Name */}
                      <td className="p-4 font-bold text-[color:var(--brand-primary)]">
                        {member.name}
                      </td>

                      {/* Departments */}
                      <td className="p-4">
                        <div className="flex flex-wrap gap-2">
                          {member.departments.map((department) => (
                            <span
                              key={department}
                              className="bg-[color:var(--brand-light)] text-[color:var(--brand-primary)] px-3 py-1 rounded-full text-xs font-semibold"
                            >
                              {department}
                            </span>
                          ))}
                        </div>
                      </td>

                      {/* Position */}
                      <td className="p-4 text-sm">
                        {member.boardRole ||
                          member.position ||
                          "Member"}
                      </td>

                      {/* Edit and delete buttons */}
                      <td className="p-4">
                        <div className="flex gap-3">
                          <button
                            onClick={() => openEditForm(member)}
                            disabled={saving}
                            title="Edit member"
                            aria-label={`Edit ${member.name}`}
                            className="p-2 rounded-lg text-[color:var(--brand-primary)] hover:bg-white transition disabled:opacity-50"
                          >
                            <Pencil size={20} />
                          </button>

                          <button
                            onClick={() => void deleteMember(member)}
                            disabled={saving}
                            title="Delete member"
                            aria-label={`Delete ${member.name}`}
                            className="p-2 rounded-lg text-red-600 hover:bg-red-100 transition disabled:opacity-50"
                          >
                            <Trash2 size={20} />
                          </button>
                        </div>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>
      </div>

      {/* Add and Edit form */}
      {showForm && (
        <div className="fixed inset-0 z-50 bg-black/50 flex justify-end">
          <div
            role="dialog"
            aria-modal="true"
            aria-labelledby="crew-form-title"
            className="w-full max-w-xl bg-white h-full overflow-y-auto p-6 md:p-8 shadow-2xl"
          >
            <div className="flex justify-between items-center mb-6">
              <h2
                id="crew-form-title"
                className="text-3xl text-[color:var(--brand-primary)]"
                style={{ fontFamily: "'Permanent Marker', cursive" }}
              >
                {editingMember ? "Edit Member" : "Add Member"}
              </h2>

              <button
                onClick={closeForm}
                disabled={saving}
                aria-label="Close form"
                className="p-2 hover:bg-gray-100 rounded-full"
              >
                <X size={24} />
              </button>
            </div>

            <form onSubmit={saveMember} className="space-y-5">
              {/* Full name */}
              <div>
                <label className="block font-bold mb-2">
                  Full Name *
                </label>

                <input
                  type="text"
                  required
                  value={draft.name}
                  onChange={(event) =>
                    setDraft({
                      ...draft,
                      name: event.target.value,
                    })
                  }
                  placeholder="Enter full name"
                  className={inputStyle}
                />
              </div>

              {/* Profile picture */}
              <div>
                <label className="block font-bold mb-2">
                  Profile Picture URL *
                </label>

                <input
                  type="text"
                  required
                  value={draft.photo}
                  onChange={(event) =>
                    setDraft({
                      ...draft,
                      photo: event.target.value,
                    })
                  }
                  placeholder="https://res.cloudinary.com/..."
                  className={inputStyle}
                />

                <p className="text-xs text-gray-500 mt-2">
                  Enter the Cloudinary image URL.
                </p>

                {(isCloudinaryUrl(draft.photo) ||
                  isExistingPhoto(draft.photo)) && (
                  <div className="mt-4 flex justify-center">
                    <div className="w-32 h-32 rounded-full overflow-hidden border-4 border-[color:var(--brand-primary)]">
                      <CloudinaryImg
                        src={draft.photo.trim()}
                        alt="Profile preview"
                        width={300}
                        className="w-full h-full object-cover"
                      />
                    </div>
                  </div>
                )}
              </div>

              {/* D-Day picture */}
              <div>
                <label className="block font-bold mb-2">
                  D-Day Picture URL
                </label>

                <input
                  type="text"
                  value={draft.ddayPhoto ?? ""}
                  onChange={(event) =>
                    setDraft({
                      ...draft,
                      ddayPhoto: event.target.value,
                    })
                  }
                  placeholder="Optional Cloudinary URL"
                  className={inputStyle}
                />
              </div>

              {/* Departments */}
              <fieldset>
                <legend className="font-bold mb-3">
                  Departments
                </legend>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                  {DEPARTMENTS.map((department) => (
                    <label
                      key={department}
                      className="flex items-center gap-2 cursor-pointer"
                    >
                      <input
                        type="checkbox"
                        checked={draft.departments.includes(
                          department
                        )}
                        onChange={() =>
                          toggleDepartment(department)
                        }
                        className="accent-[color:var(--brand-primary)] w-4 h-4"
                      />

                      {department}
                    </label>
                  ))}
                </div>
              </fieldset>

              {/* Board member */}
              <label className="flex items-center gap-3 font-semibold cursor-pointer">
                <input
                  type="checkbox"
                  checked={draft.isBoard}
                  onChange={(event) =>
                    setDraft({
                      ...draft,
                      isBoard: event.target.checked,
                      boardRole: event.target.checked
                        ? draft.boardRole
                        : "",
                      departments: draft.departments.filter(
                        (department) => department !== "Board"
                      ),
                    })
                  }
                  className="accent-[color:var(--brand-primary)] w-4 h-4"
                />

                Board Member
              </label>

              {/* Board role */}
              {draft.isBoard && (
                <div>
                  <label className="block font-bold mb-2">
                    Board Role *
                  </label>

                  <input
                    type="text"
                    required
                    value={draft.boardRole ?? ""}
                    onChange={(event) =>
                      setDraft({
                        ...draft,
                        boardRole: event.target.value,
                      })
                    }
                    placeholder="President, Vice President..."
                    className={inputStyle}
                  />
                </div>
              )}

              {/* Department head */}
              <label className="flex items-center gap-3 font-semibold cursor-pointer">
                <input
                  type="checkbox"
                  checked={draft.isHead}
                  onChange={(event) =>
                    setDraft({
                      ...draft,
                      isHead: event.target.checked,
                    })
                  }
                  className="accent-[color:var(--brand-primary)] w-4 h-4"
                />

                Department Head
              </label>

              {/* Position */}
              <div>
                <label className="block font-bold mb-2">
                  Position {draft.isHead ? "*" : ""}
                </label>

                <input
                  type="text"
                  required={draft.isHead}
                  value={draft.position}
                  onChange={(event) =>
                    setDraft({
                      ...draft,
                      position: event.target.value,
                    })
                  }
                  placeholder="Head of Challenge Organizers"
                  className={inputStyle}
                />
              </div>

              {/* Social media */}
              <h3 className="text-xl font-bold text-[color:var(--brand-primary)] border-t pt-5">
                Social Media
              </h3>

              <div>
                <label className="block font-bold mb-2">
                  Instagram
                </label>

                <input
                  type="url"
                  value={draft.links.instagram ?? ""}
                  onChange={(event) =>
                    setDraft({
                      ...draft,
                      links: {
                        ...draft.links,
                        instagram: event.target.value,
                      },
                    })
                  }
                  placeholder="https://www.instagram.com/..."
                  className={inputStyle}
                />
              </div>

              <div>
                <label className="block font-bold mb-2">
                  Facebook
                </label>

                <input
                  type="url"
                  value={draft.links.facebook ?? ""}
                  onChange={(event) =>
                    setDraft({
                      ...draft,
                      links: {
                        ...draft.links,
                        facebook: event.target.value,
                      },
                    })
                  }
                  placeholder="https://www.facebook.com/..."
                  className={inputStyle}
                />
              </div>

              <div>
                <label className="block font-bold mb-2">
                  LinkedIn
                </label>

                <input
                  type="url"
                  value={draft.links.linkedin ?? ""}
                  onChange={(event) =>
                    setDraft({
                      ...draft,
                      links: {
                        ...draft.links,
                        linkedin: event.target.value,
                      },
                    })
                  }
                  placeholder="https://www.linkedin.com/in/..."
                  className={inputStyle}
                />
              </div>

              {/* Form validation errors */}
              {formError && (
                <div
                  role="alert"
                  className="bg-red-100 text-red-700 p-4 rounded-xl"
                >
                  {formError}
                </div>
              )}

              {/* Save and cancel */}
              <div className="flex gap-4 pt-5 border-t">
                <button
                  type="button"
                  onClick={closeForm}
                  disabled={saving}
                  className="flex-1 px-4 py-3 border-2 border-gray-300 rounded-xl font-bold hover:bg-gray-100 transition"
                >
                  Cancel
                </button>

                <button
                  type="submit"
                  disabled={saving}
                  className={`${primaryButton} flex-1`}
                >
                  {saving
                    ? "Saving..."
                    : editingMember
                      ? "Save Changes"
                      : "Add Member"}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};

export default CrewAdmin;