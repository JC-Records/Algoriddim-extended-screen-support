const state = {
  currentUser: JSON.parse(localStorage.getItem("cds_current_user") || "null"),
  employees: JSON.parse(localStorage.getItem("cds_employees") || "[]"),
  roster: JSON.parse(localStorage.getItem("cds_roster") || "[]"),
  timeLogs: JSON.parse(localStorage.getItem("cds_time_logs") || "[]"),
  leaveRequests: JSON.parse(localStorage.getItem("cds_leave") || "[]"),
  dogs: JSON.parse(localStorage.getItem("cds_dogs") || "[]"),
  bookings: JSON.parse(localStorage.getItem("cds_bookings") || "[]"),
  dogDoorLogs: JSON.parse(localStorage.getItem("cds_door_logs") || "[]")
};

const ids = (id) => document.getElementById(id);

const save = () => {
  localStorage.setItem("cds_current_user", JSON.stringify(state.currentUser));
  localStorage.setItem("cds_employees", JSON.stringify(state.employees));
  localStorage.setItem("cds_roster", JSON.stringify(state.roster));
  localStorage.setItem("cds_time_logs", JSON.stringify(state.timeLogs));
  localStorage.setItem("cds_leave", JSON.stringify(state.leaveRequests));
  localStorage.setItem("cds_dogs", JSON.stringify(state.dogs));
  localStorage.setItem("cds_bookings", JSON.stringify(state.bookings));
  localStorage.setItem("cds_door_logs", JSON.stringify(state.dogDoorLogs));
};

function renderList(targetId, items, formatter) {
  const target = ids(targetId);
  target.innerHTML = "";
  items.forEach((item) => {
    const li = document.createElement("li");
    li.textContent = formatter(item);
    target.appendChild(li);
  });
}

function renderRosterCalendar() {
  const box = ids("rosterCalendar");
  if (!state.roster.length) {
    box.textContent = "No shifts yet. Add a shift above.";
    return;
  }
  box.innerHTML = state.roster
    .sort((a, b) => a.date.localeCompare(b.date))
    .map((shift) => `<strong>${shift.date}</strong>: ${shift.shift}`)
    .join("<br>");
}

function findEmployeeNumber(name) {
  const found = state.employees.find((e) => e.name.toLowerCase() === name.toLowerCase());
  return found ? found.number : "Not set";
}

function renderAll() {
  const userText = state.currentUser
    ? `Signed in as ${state.currentUser.name} (${state.currentUser.role})`
    : "Nobody signed in.";
  ids("currentUserLabel").textContent = userText;

  ids("staffSection").classList.toggle("hidden", state.currentUser?.role !== "staff");
  ids("customerSection").classList.toggle("hidden", state.currentUser?.role !== "customer");

  renderList("employeeList", state.employees, (e) => `${e.name} • #${e.number} • ${e.position}`);
  renderRosterCalendar();
  renderList(
    "timeLogList",
    state.timeLogs,
    (l) => `${l.time} | ${l.name} (#${l.employeeNumber}) ${l.action}`
  );
  renderList(
    "leaveList",
    state.leaveRequests,
    (r) => `${r.name}: ${r.type} ${r.from}→${r.to} (${r.reason}) ${r.certificate ? `| cert: ${r.certificate}` : ""}`
  );
  renderList(
    "dogList",
    state.dogs,
    (d) => `${d.name} (${d.breed}, ${d.age}y) • Owner ${d.ownerPhone} • Vet ${d.vet} • ${d.vax}`
  );
  renderList(
    "bookingList",
    state.bookings,
    (b) => `${b.date} • ${b.dog} • ${b.service}${b.notes ? ` • ${b.notes}` : ""}`
  );
  renderList(
    "doorLogList",
    state.dogDoorLogs,
    (d) => `${d.time}: ${d.dog} ${d.action}`
  );
}

function makeQr(canvasId, payload) {
  QRCode.toCanvas(ids(canvasId), payload, {
    width: 180,
    margin: 1,
    color: { dark: "#2d1d46", light: "#ffffff" }
  });
}

ids("loginForm").addEventListener("submit", (e) => {
  e.preventDefault();
  state.currentUser = {
    email: ids("loginEmail").value,
    name: ids("loginName").value,
    role: ids("loginRole").value
  };
  save();
  renderAll();
  e.target.reset();
});

ids("employeeForm").addEventListener("submit", (e) => {
  e.preventDefault();
  const employee = {
    name: ids("employeeName").value,
    number: ids("employeeNumber").value,
    position: ids("employeePosition").value
  };
  state.employees = state.employees.filter((x) => x.number !== employee.number);
  state.employees.push(employee);
  save();
  renderAll();
  e.target.reset();
});

ids("rosterForm").addEventListener("submit", (e) => {
  e.preventDefault();
  state.roster.push({ date: ids("rosterDate").value, shift: ids("rosterShift").value });
  save();
  renderAll();
  e.target.reset();
});

ids("clockToggleBtn").addEventListener("click", () => {
  if (!state.currentUser || state.currentUser.role !== "staff") {
    alert("Sign in as staff first.");
    return;
  }
  const last = [...state.timeLogs].reverse().find((l) => l.email === state.currentUser.email);
  const action = !last || last.action === "CLOCK OUT" ? "CLOCK IN" : "CLOCK OUT";
  state.timeLogs.unshift({
    email: state.currentUser.email,
    name: state.currentUser.name,
    employeeNumber: findEmployeeNumber(state.currentUser.name),
    action,
    time: new Date().toLocaleString()
  });
  save();
  renderAll();
});

ids("leaveForm").addEventListener("submit", (e) => {
  e.preventDefault();
  if (!state.currentUser || state.currentUser.role !== "staff") {
    alert("Sign in as staff first.");
    return;
  }
  state.leaveRequests.unshift({
    name: state.currentUser.name,
    type: ids("leaveType").value,
    from: ids("leaveFrom").value,
    to: ids("leaveTo").value,
    reason: ids("leaveReason").value,
    certificate: ids("certificateFile").files[0]?.name || ""
  });
  save();
  renderAll();
  e.target.reset();
});

ids("dogForm").addEventListener("submit", (e) => {
  e.preventDefault();
  const dog = {
    name: ids("dogName").value,
    breed: ids("dogBreed").value,
    age: ids("dogAge").value,
    ownerPhone: ids("ownerPhone").value,
    vet: ids("preferredVet").value,
    vax: ids("vaccinationStatus").value
  };
  state.dogs = state.dogs.filter((d) => d.name.toLowerCase() !== dog.name.toLowerCase());
  state.dogs.push(dog);
  save();
  renderAll();
  e.target.reset();
});

ids("bookingForm").addEventListener("submit", (e) => {
  e.preventDefault();
  state.bookings.unshift({
    dog: ids("bookingDog").value,
    date: ids("bookingDate").value,
    service: ids("bookingService").value,
    notes: ids("bookingNotes").value
  });
  save();
  renderAll();
  e.target.reset();
});

ids("doorScanForm").addEventListener("submit", (e) => {
  e.preventDefault();
  const action = ids("doorAction").value;
  const dog = ids("doorDogName").value;
  state.dogDoorLogs.unshift({
    dog,
    action: action === "check-in" ? "checked in" : "checked out",
    time: new Date().toLocaleString()
  });
  save();
  renderAll();
  e.target.reset();
});

makeQr("staffQrCanvas", "CHEEKY_DOG_STAFF_CLOCK");
makeQr("doorInQrCanvas", "CHEEKY_DOG_DOOR_CHECK_IN");
makeQr("doorOutQrCanvas", "CHEEKY_DOG_DOOR_CHECK_OUT");
renderAll();
