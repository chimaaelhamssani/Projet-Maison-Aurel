const normalize = value => String(value ?? "")
  .normalize("NFD")
  .replace(/[\u0300-\u036f]/g, "")
  .toLocaleLowerCase("fr");

export function bindSelectSearch(search, select, items, { valueOf, labelOf, placeholder }) {
  const unique = [...new Map(items.map(item => [String(valueOf(item)), item])).values()]
    .sort((a, b) => labelOf(a).localeCompare(labelOf(b), "fr", { sensitivity: "base" }));
  const option = (label, value, disabled = false) => {
    const node = document.createElement("option");
    node.textContent = label;
    node.value = value;
    node.disabled = disabled;
    return node;
  };
  const render = () => {
    const selected = select.value;
    const query = normalize(search.value);
    const matches = unique.filter(item => normalize(labelOf(item)).includes(query));
    const selectedItem = unique.find(item => String(valueOf(item)) === selected);
    const visible = matches.slice();
    if (selectedItem && !visible.some(item => String(valueOf(item)) === selected))
      visible.unshift(selectedItem);

    const options = [option(placeholder, "")];
    if (query && matches.length === 0) options.push(option("Aucun résultat", "", true));
    for (const item of visible)
      options.push(option(labelOf(item), String(valueOf(item))));
    select.replaceChildren(...options);
    if (selectedItem) select.value = selected;
  };

  search.addEventListener("input", render);
  select.addEventListener("change", () => {
    const selected = unique.find(item => String(valueOf(item)) === select.value);
    search.value = selected ? labelOf(selected) : "";
  });
  render();
}
