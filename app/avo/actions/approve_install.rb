# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class Avo::Actions::ApproveInstall < Avo::BaseAction
  self.name = "Approve install"

  def handle(query:, **)
    query.each(&:approve!)
    succeed "Approved #{query.count} install(s)."
  end
end
