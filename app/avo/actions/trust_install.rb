# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class Avo::Actions::TrustInstall < Avo::BaseAction
  self.name = "Trust install"
  self.message = "Its unflagged batches will be approved without review. Continue?"

  def handle(query:, **)
    query.each { |install| install.update!(trusted: true) unless install.suspended? }
    succeed "Trusted #{query.count} install(s)."
  end
end
