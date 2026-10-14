# SPDX-FileCopyrightText: 2026 Reza Jelveh
# SPDX-License-Identifier: MIT
class Account::InstallsController < Account::ApplicationController
  account_load_and_authorize_resource :install, through: :team, through_association: :installs, member_actions: [:reset_token]

  # GET /account/teams/:team_id/installs
  # GET /account/teams/:team_id/installs.json
  def index
    delegate_json_to_api
  end

  # GET /account/installs/:id
  # GET /account/installs/:id.json
  def show
    delegate_json_to_api
  end

  # GET /account/teams/:team_id/installs/new
  def new
  end

  # GET /account/installs/:id/edit
  def edit
  end

  # POST /account/teams/:team_id/installs
  # POST /account/teams/:team_id/installs.json
  def create
    respond_to do |format|
      if @install.save
        # The raw token is shown once on this response, never redirected through the session.
        format.html do
          @child_object = @install
          render :show, status: :created
        end
        format.json { render :show, status: :created, location: [:account, @install] }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @install.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /account/installs/:id
  # PATCH/PUT /account/installs/:id.json
  def update
    respond_to do |format|
      if @install.update(install_params)
        format.html { redirect_to [:account, @install], notice: I18n.t("installs.notifications.updated") }
        format.json { render :show, status: :ok, location: [:account, @install] }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @install.errors, status: :unprocessable_entity }
      end
    end
  end

  # POST /account/installs/:id/reset_token
  def reset_token
    @install.reset_token!
    render :show
  end

  # DELETE /account/installs/:id
  # DELETE /account/installs/:id.json
  def destroy
    @install.destroy
    respond_to do |format|
      format.html { redirect_to [:account, @team, :installs], notice: I18n.t("installs.notifications.destroyed") }
      format.json { head :no_content }
    end
  end

  private

  if defined?(Api::V1::ApplicationController)
    include strong_parameters_from_api
  end

  def process_params(strong_params)
    # 🚅 super scaffolding will insert processing for new fields above this line.
  end
end
