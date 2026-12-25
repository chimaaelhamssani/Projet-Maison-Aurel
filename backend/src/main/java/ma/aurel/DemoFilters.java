package ma.aurel;

final class DemoFilters {
  private DemoFilters() {}

  static String category(String alias) {
    return " (" + alias + ".libelle not ilike '%[DÉMO]%' and coalesce(" + alias
        + ".description, '') not ilike '%donnée de démonstration%') ";
  }

  static String client(String alias) {
    return " ((lower(coalesce(" + alias + ".email, '')) not like 'demo.client%@maison-aurel.test' "
        + "or lower(coalesce(" + alias + ".email, '')) = 'demo.client@maison-aurel.test') "
        + "and not exists (select 1 from compte demo_account where demo_account.id_compte = "
        + alias + ".id_compte and lower(demo_account.email) like '%@demo.maison-aurel.test')) ";
  }

  static String reservation(String alias) {
    return " (coalesce(" + alias + ".remarques, '') not ilike '%demo%' "
        + "and coalesce(" + alias + ".remarques, '') not ilike ('%'||chr(201)||'mo%') "
        + "and exists (select 1 from categorie_chambre data_category where data_category.id_categorie = "
        + alias + ".id_categorie and " + category("data_category") + ") "
        + "and exists (select 1 from client data_client where data_client.id_client = "
        + alias + ".id_client and " + client("data_client") + ")) ";
  }

  static String service(String alias) {
    return " (" + alias + ".libelle not ilike 'Démo%') ";
  }

  static String offer(String alias) {
    return " (" + alias + ".code_offre not ilike 'DEMO%' and " + alias + ".titre not ilike 'Démo%') ";
  }

  static String packageName(String alias) {
    return " (" + alias + ".libelle not ilike 'Démo%') ";
  }

  static String employee(String alias) {
    return " (exists (select 1 from employe_compte ec join compte c on c.id_compte = ec.id_compte "
        + "where ec.id_employe = " + alias
        + ".id_employe and lower(c.email) not like '%@demo.maison-aurel.test')) ";
  }

  static String account(String alias) {
    return " (lower(coalesce(" + alias + ".email, '')) not like '%@demo.maison-aurel.test' "
        + "and (lower(coalesce(" + alias + ".email, '')) not like 'demo.client%@maison-aurel.test' "
        + "or lower(coalesce(" + alias + ".email, '')) = 'demo.client@maison-aurel.test')) ";
  }

  static String complaint(String alias) {
    return " (coalesce(" + alias + ".message, '') not ilike '%[DÉMO]%' and (" + alias
        + ".id_client is null or exists (select 1 from client data_client where data_client.id_client = "
        + alias + ".id_client and " + client("data_client") + "))) ";
  }
}
