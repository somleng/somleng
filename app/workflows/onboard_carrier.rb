class OnboardCarrier < ApplicationWorkflow
  attr_reader :name, :country_code, :owner_params, :restricted, :website, :subdomain, :billing_currency, :rating_engine_client

  def initialize(**params)
    super()
    @name = params.fetch(:name)
    @country_code = params.fetch(:country_code)
    @restricted = params.fetch(:restricted)
    @subdomain = params.fetch(:subdomain)
    @website = params.fetch(:website)
    @owner_params = params.fetch(:owner)
    @billing_currency = params.fetch(:billing_currency)
    @rating_engine_client = params.fetch(:rating_engine_client) { RatingEngineClient.new }
  end

  def call
    ApplicationRecord.transaction do
      carrier = create_carrier
      create_oauth_application(carrier)
      owner = onboard_carrier_owner(carrier:, **owner_params)

      rating_engine_client.upsert_charging_profile(carrier)

      [ carrier, owner ]
    end
  end

  private

  def create_carrier
    Carrier.create!(
      name:,
      country_code:,
      website:,
      subdomain:,
      restricted:,
      billing_currency:,
    )
  end

  def create_oauth_application(carrier)
    OAuthApplication.create!(
      name: carrier.name,
      owner: carrier,
      redirect_uri: "https://example.com/oauth/callback",
      scopes: "carrier_api"
    )
  end

  def onboard_carrier_owner(**params)
    user_params = params.reverse_merge(
      carrier_role: :owner
    )

    user_params.key?(:password) ? User.create!(user_params) : User.invite!(user_params)
  end
end
