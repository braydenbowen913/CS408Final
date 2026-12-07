module NavigationHelper
  def workspace_link(label, path, active:)
    link_to label, path, class: "nav-link px-2 py-1 rounded-2#{' active' if active}", aria: { current: active ? "page" : nil }
  end
end
