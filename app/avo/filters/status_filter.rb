# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class Avo::Filters::StatusFilter < Avo::Filters::SelectFilter
  self.name = "Status"

  def apply(request, query, value)
    value.present? ? query.where(status: value) : query
  end

  def options
    arguments[:statuses].index_by(&:itself)
  end
end
